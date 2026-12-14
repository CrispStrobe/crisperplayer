// SPDX-License-Identifier: MIT
// Text embeddings from BERT and XLM-RoBERTa models (GGUF files with the usual
// names), on ggml. The tokenizers are CrispEmbed's; this encoder covers the
// plain architecture (absolute positions, norm after each block).
#include <algorithm>
#include <cmath>
#include <cstdlib>
#include <cstring>
#include <memory>
#include <stdexcept>
#include <string>
#include <vector>

#include "crisper_speech.h"
#include "ggml-alloc.h"
#include "ggml-backend.h"
#include "ggml-cpu.h"
#include "ggml.h"
#include "gguf.h"
#include "tokenizer.h"

namespace {
struct Delete {
  void operator()(gguf_context* p) const { gguf_free(p); }
  void operator()(ggml_context* p) const { ggml_free(p); }
  void operator()(ggml_backend* p) const { ggml_backend_free(p); }
  void operator()(ggml_gallocr* p) const { ggml_gallocr_free(p); }
};
template <class T>
using Owned = std::unique_ptr<T, Delete>;

struct Layer {
  ggml_tensor *q, *qb, *k, *kb, *v, *vb, *o, *ob, *n1, *n1b, *n2, *n2b, *f1,
      *f1b, *f2, *f2b;
};

class Embedder {
 public:
  Embedder(const char* path, int threads) {
    ggml_context* raw = nullptr;
    file_.reset(gguf_init_from_file(path, {false, &raw}));
    weights_.reset(raw);
    if (!file_ || !weights_) throw std::runtime_error("The model cannot be read");
    tokens_ = tensor("token_embd.weight");
    positions_ = tensor("position_embd.weight");
    types_ = optional("token_types.weight");
    norm_ = tensor("token_embd_norm.weight");
    norm_bias_ = tensor("token_embd_norm.bias");
    for (int i = 0;; i++) {
      const std::string at = "blk." + std::to_string(i) + ".";
      if (!optional(at + "attn_q.weight")) break;
      layers_.push_back(
          {tensor(at + "attn_q.weight"), tensor(at + "attn_q.bias"),
           tensor(at + "attn_k.weight"), tensor(at + "attn_k.bias"),
           tensor(at + "attn_v.weight"), tensor(at + "attn_v.bias"),
           tensor(at + "attn_output.weight"), tensor(at + "attn_output.bias"),
           tensor(at + "attn_output_norm.weight"), tensor(at + "attn_output_norm.bias"),
           tensor(at + "layer_output_norm.weight"), tensor(at + "layer_output_norm.bias"),
           tensor(at + "ffn_up.weight"), tensor(at + "ffn_up.bias"),
           tensor(at + "ffn_down.weight"), tensor(at + "ffn_down.bias")});
    }
    heads_ = number("bert.attention.head_count", 0);
    if (layers_.empty() || heads_ < 1 || dim() % heads_ != 0) {
      throw std::runtime_error("This kind of model is not supported");
    }
    pooling_ = number("bert.pooling_type", 1);
    const int64_t eps = gguf_find_key(file_.get(), "bert.attention.layer_norm_epsilon");
    if (eps >= 0) eps_ = gguf_get_val_f32(file_.get(), eps);
    loadTokenizer();
    backend_.reset(ggml_backend_cpu_init());
    ggml_backend_cpu_set_n_threads(backend_.get(), std::clamp(threads, 1, 16));
    allocator_.reset(
        ggml_gallocr_new(ggml_backend_get_default_buffer_type(backend_.get())));
  }

  int dim() const { return static_cast<int>(tokens_->ne[0]); }

  void embed(const std::string& text, float* out) {
    const embed_tokens input =
        sentencepiece_ ? spm_.encode(text) : wordpiece_.encode(text);
    // The tokenizers may pad; only real tokens count.
    std::vector<int32_t> ids;
    for (size_t i = 0; i < input.ids.size(); i++) {
      if (input.attn_mask[i]) ids.push_back(input.ids[i]);
    }
    const int n = static_cast<int>(ids.size());
    if (n == 0) throw std::runtime_error("A text has no words");

    std::vector<uint8_t> memory(ggml_tensor_overhead() * 2048 +
                                ggml_graph_overhead_custom(2048, false));
    Owned<ggml_context> context(
        ggml_init({memory.size(), memory.data(), true}));
    ggml_context* c = context.get();
    ggml_tensor* id = ggml_new_tensor_1d(c, GGML_TYPE_I32, n);
    ggml_tensor* position = ggml_new_tensor_1d(c, GGML_TYPE_I32, n);
    ggml_tensor* type = ggml_new_tensor_1d(c, GGML_TYPE_I32, n);
    for (ggml_tensor* t : {id, position, type}) ggml_set_input(t);

    ggml_tensor* x = ggml_add(c, ggml_get_rows(c, tokens_, id),
                              ggml_get_rows(c, positions_, position));
    if (types_) x = ggml_add(c, x, ggml_get_rows(c, types_, type));
    x = normalize(c, x, norm_, norm_bias_);
    const int size = dim() / heads_;
    const auto split = [&](ggml_tensor* w, ggml_tensor* b) {
      return ggml_permute(
          c, ggml_reshape_3d(c, linear(c, x, w, b), size, heads_, n), 0, 2, 1,
          3);
    };
    for (const Layer& l : layers_) {
      ggml_tensor* q = split(l.q, l.qb);
      ggml_tensor* k = split(l.k, l.kb);
      ggml_tensor* v = ggml_cont(c, ggml_transpose(c, split(l.v, l.vb)));
      ggml_tensor* score = ggml_soft_max_ext(
          c, ggml_mul_mat(c, k, q), nullptr,
          1.0f / std::sqrt(static_cast<float>(size)), 0.0f);
      ggml_tensor* y = ggml_permute(c, ggml_mul_mat(c, v, score), 0, 2, 1, 3);
      y = linear(c, ggml_cont_2d(c, y, dim(), n), l.o, l.ob);
      x = normalize(c, ggml_add(c, x, y), l.n1, l.n1b);
      y = ggml_gelu_erf(c, linear(c, x, l.f1, l.f1b));
      x = normalize(c, ggml_add(c, x, linear(c, y, l.f2, l.f2b)), l.n2, l.n2b);
    }
    ggml_set_output(x);
    ggml_cgraph* graph = ggml_new_graph_custom(c, 2048, false);
    ggml_build_forward_expand(graph, x);
    if (!ggml_gallocr_alloc_graph(allocator_.get(), graph)) {
      throw std::runtime_error("Not enough memory");
    }
    std::vector<int32_t> numbers(n, 0);
    if (types_) ggml_backend_tensor_set(type, numbers.data(), 0, n * 4);
    ggml_backend_tensor_set(id, ids.data(), 0, n * 4);
    for (int i = 0; i < n; i++) numbers[i] = i;
    ggml_backend_tensor_set(position, numbers.data(), 0, n * 4);
    if (ggml_backend_graph_compute(backend_.get(), graph) !=
        GGML_STATUS_SUCCESS) {
      throw std::runtime_error("The computation failed");
    }

    std::vector<float> rows(static_cast<size_t>(n) * dim());
    ggml_backend_tensor_get(x, rows.data(), 0, rows.size() * 4);
    std::fill(out, out + dim(), 0.0f);
    const int from = pooling_ == 3 ? n - 1 : 0;
    const int to = pooling_ == 2 ? 1 : n;
    for (int t = from; t < to; t++) {
      for (int i = 0; i < dim(); i++) {
        out[i] += rows[static_cast<size_t>(t) * dim() + i];
      }
    }
    float length = 0;
    for (int i = 0; i < dim(); i++) length += out[i] * out[i];
    length = std::sqrt(std::max(length, 1e-12f));
    for (int i = 0; i < dim(); i++) out[i] /= length;
  }

 private:
  ggml_tensor* optional(const std::string& name) const {
    return ggml_get_tensor(weights_.get(), name.c_str());
  }
  ggml_tensor* tensor(const std::string& name) const {
    ggml_tensor* t = optional(name);
    if (!t) throw std::runtime_error("This kind of model is not supported");
    return t;
  }
  int number(const char* key, int fallback) const {
    const int64_t at = gguf_find_key(file_.get(), key);
    return at < 0 || gguf_get_kv_type(file_.get(), at) != GGUF_TYPE_UINT32
               ? fallback
               : static_cast<int>(gguf_get_val_u32(file_.get(), at));
  }
  static ggml_tensor* linear(ggml_context* c, ggml_tensor* x, ggml_tensor* w,
                             ggml_tensor* b) {
    return ggml_add(c, ggml_mul_mat(c, w, x), b);
  }
  ggml_tensor* normalize(ggml_context* c, ggml_tensor* x, ggml_tensor* w,
                         ggml_tensor* b) const {
    return ggml_add(c, ggml_mul(c, ggml_norm(c, x, eps_), w), b);
  }

  void loadTokenizer() {
    const gguf_context* g = file_.get();
    const int64_t at = gguf_find_key(g, "tokenizer.ggml.tokens");
    if (at < 0 || gguf_get_kv_type(g, at) != GGUF_TYPE_ARRAY ||
        gguf_get_arr_type(g, at) != GGUF_TYPE_STRING) {
      throw std::runtime_error("This kind of model is not supported");
    }
    std::vector<std::string> words(gguf_get_arr_n(g, at));
    for (size_t i = 0; i < words.size(); i++) {
      words[i] = gguf_get_arr_str(g, at, i);
    }
    const int limit = std::min<int>(512, static_cast<int>(positions_->ne[1]));
    const int64_t family = gguf_find_key(g, "tokenizer.ggml.model");
    const std::string kind = family < 0 ? "" : gguf_get_val_str(g, family);
    sentencepiece_ = kind == "llama" || kind == "t5";
    if (!sentencepiece_ && kind != "bert") {
      throw std::runtime_error("This kind of model is not supported");
    }
    if (sentencepiece_) {
      std::vector<float> scores;
      const int64_t s = gguf_find_key(g, "tokenizer.ggml.scores");
      if (s >= 0 && gguf_get_arr_type(g, s) == GGUF_TYPE_FLOAT32) {
        const auto* data = static_cast<const float*>(gguf_get_arr_data(g, s));
        scores.assign(data, data + gguf_get_arr_n(g, s));
      }
      spm_.load(words, scores, number("tokenizer.ggml.bos_token_id", 0),
                number("tokenizer.ggml.eos_token_id", 2),
                number("tokenizer.ggml.unknown_token_id", 3),
                number("tokenizer.ggml.padding_token_id", 1), limit);
      spm_.set_hf_normalize(true);
    } else {
      const bool cased = std::any_of(
          words.begin(), words.end(), [](const std::string& w) {
            return w.size() == 1 && w[0] >= 'A' && w[0] <= 'Z';
          });
      wordpiece_.load(words, number("tokenizer.ggml.cls_token_id", 101),
                      number("tokenizer.ggml.separator_token_id", 102),
                      number("tokenizer.ggml.unknown_token_id", 100),
                      number("tokenizer.ggml.padding_token_id", 0), limit,
                      !cased);
    }
  }

  Owned<gguf_context> file_;
  Owned<ggml_context> weights_;
  Owned<ggml_backend> backend_;
  Owned<ggml_gallocr> allocator_;
  ggml_tensor *tokens_, *positions_, *types_, *norm_, *norm_bias_;
  std::vector<Layer> layers_;
  int heads_ = 0, pooling_ = 1;
  float eps_ = 1e-12f;
  bool sentencepiece_ = false;
  SentencePieceTokenizer spm_;
  WordPieceTokenizer wordpiece_;
};

}  // namespace

extern "C" float* crisper_embed(const char* model, const char* const* texts,
                                int32_t count, int32_t threads,
                                crisper_speech_job* job, int32_t* dim,
                                char** error) {
  *error = nullptr;
  *dim = 0;
  float* out = nullptr;
  try {
    Embedder embedder(model, threads);
    const size_t width = static_cast<size_t>(embedder.dim());
    out = static_cast<float*>(
        std::malloc(std::max<size_t>(1, width * count * sizeof(float))));
    if (!out) throw std::runtime_error("Not enough memory");
    for (int32_t i = 0; i < count; i++) {
      if (__atomic_load_n(&job->cancel, __ATOMIC_RELAXED)) {
        throw std::runtime_error("Cancelled");
      }
      embedder.embed(texts[i], out + width * i);
      __atomic_store_n(&job->progress_ms, i + 1, __ATOMIC_RELAXED);
    }
    *dim = static_cast<int32_t>(width);
    return out;
  } catch (const std::exception& e) {
    *error = strdup(e.what());
  }
  std::free(out);
  return nullptr;
}
