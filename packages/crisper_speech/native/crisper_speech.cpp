// SPDX-License-Identifier: MIT
#include "crisper_speech.h"

#include <algorithm>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <memory>
#include <stdexcept>
#include <string>
#include <vector>

#include "crispasr.h"
#include "pcm_source.h"

namespace {
// A long recording is transcribed in parts, so that memory stays bounded.
constexpr size_t kPart = size_t{PcmSource::kRate} * 300;
constexpr size_t kSecond = PcmSource::kRate;

struct Run {
  crisper_speech_job* job;
  int64_t start_ms, length_ms;
};

bool cancelled(const crisper_speech_job* job) {
  return __atomic_load_n(&job->cancel, __ATOMIC_RELAXED) != 0;
}

void report(crisper_speech_job* job, int64_t ms) {
  __atomic_store_n(&job->progress_ms, static_cast<int32_t>(ms),
                   __ATOMIC_RELAXED);
}

std::string quoted(const std::string& text) {
  std::string out = "\"";
  for (const unsigned char c : text) {
    if (c == '"' || c == '\\') {
      out += '\\';
      out += static_cast<char>(c);
    } else if (c < 0x20) {
      char code[8];
      std::snprintf(code, sizeof code, "\\u%04x", c);
      out += code;
    } else {
      out += static_cast<char>(c);
    }
  }
  return out + '"';
}

void quiet(ggml_log_level, const char*, void*) {}

struct Free {
  void operator()(whisper_context* c) const { whisper_free(c); }
};

std::string transcribe(const char* model, const char* audio,
                       std::string language, int threads,
                       crisper_speech_job* job) {
  whisper_log_set(quiet, nullptr);
  const auto source = PcmSource::open(audio);
  whisper_context_params options = whisper_context_default_params();
  options.use_gpu = false;
  std::unique_ptr<whisper_context, Free> context(
      whisper_init_from_file_with_params(model, options));
  if (!context) throw std::runtime_error("The model cannot be read");
  if (language != "auto" && whisper_lang_id(language.c_str()) < 0) {
    throw std::runtime_error("The model does not know this language");
  }
  if (!whisper_is_multilingual(context.get())) language = "en";

  std::string segments;
  std::vector<float> pcm;
  int64_t done = 0;  // samples before pcm[0]
  bool more = true;
  while (true) {
    while (more && pcm.size() < kPart) {
      if (cancelled(job)) return "{\"cancelled\":true}";
      more = source->read(pcm);
    }
    if (pcm.empty()) break;
    const size_t real = pcm.size();
    // Whisper ignores less than a second; a short end is padded.
    if (real < kSecond + kSecond / 10) pcm.resize(kSecond + kSecond / 10);

    Run run{job, done * 1000 / PcmSource::kRate,
            static_cast<int64_t>(real) * 1000 / PcmSource::kRate};
    whisper_full_params params =
        whisper_full_default_params(CRISPASR_SAMPLING_GREEDY);
    params.n_threads = std::clamp(threads, 1, 16);
    params.language = language.c_str();
    params.print_progress = params.print_realtime = false;
    params.print_special = params.print_timestamps = false;
    params.abort_callback = [](void* data) {
      return cancelled(static_cast<Run*>(data)->job);
    };
    params.abort_callback_user_data = &run;
    params.progress_callback = [](whisper_context*, whisper_state*, int percent,
                                  void* data) {
      const Run* r = static_cast<Run*>(data);
      report(r->job, r->start_ms + r->length_ms * percent / 100);
    };
    params.progress_callback_user_data = &run;
    const int failed = whisper_full(context.get(), params, pcm.data(),
                                    static_cast<int>(pcm.size()));
    if (cancelled(job)) return "{\"cancelled\":true}";
    if (failed != 0) throw std::runtime_error("The transcription failed");
    if (language == "auto") {
      language = whisper_lang_str(whisper_full_lang_id(context.get()));
    }

    int count = whisper_full_n_segments(context.get());
    size_t used = real;
    if (more && count > 1) {
      // The last sentence may be cut off: it is heard again in the next part.
      const int64_t start =
          whisper_full_get_segment_t0(context.get(), count - 1) *
          PcmSource::kRate / 100;
      if (start > static_cast<int64_t>(real / 2) &&
          start < static_cast<int64_t>(real)) {
        used = static_cast<size_t>(start);
        count--;
      }
    }
    for (int i = 0; i < count; i++) {
      const int64_t from = std::min(
          whisper_full_get_segment_t0(context.get(), i) * 10, run.length_ms);
      const int64_t to = std::min(
          whisper_full_get_segment_t1(context.get(), i) * 10, run.length_ms);
      if (!segments.empty()) segments += ',';
      segments += "{\"offsets\":{\"from\":" +
                  std::to_string(run.start_ms + from) +
                  ",\"to\":" + std::to_string(run.start_ms + to) +
                  "},\"text\":" +
                  quoted(whisper_full_get_segment_text(context.get(), i)) + '}';
    }
    done += static_cast<int64_t>(used);
    report(job, done * 1000 / PcmSource::kRate);
    if (!more) break;
    pcm.erase(pcm.begin(), pcm.begin() + static_cast<ptrdiff_t>(used));
  }
  return "{\"result\":{\"language\":" + quoted(language) +
         "},\"transcription\":[" + segments + "]}";
}
}  // namespace

extern "C" char* crisper_speech_transcribe(const char* model, const char* audio,
                                           const char* language,
                                           int32_t threads,
                                           crisper_speech_job* job) {
  std::string result;
  try {
    result = transcribe(model, audio, language, threads, job);
  } catch (const std::exception& e) {
    result = "{\"error\":" + quoted(e.what()) + '}';
  } catch (...) {
    result = "{\"error\":\"The transcription failed\"}";
  }
  char* out = static_cast<char*>(std::malloc(result.size() + 1));
  if (out) std::memcpy(out, result.c_str(), result.size() + 1);
  return out;
}

extern "C" void crisper_speech_free(void* memory) { std::free(memory); }
