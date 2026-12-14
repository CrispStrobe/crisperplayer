// SPDX-License-Identifier: MIT
// 16-bit WAV only: for tests on hosts without a system decoder here.
#if !defined(__APPLE__) && !defined(__ANDROID__)
#include <cstring>
#include <fstream>
#include <stdexcept>

#include "pcm_source.h"

namespace {
class WavSource final : public PcmSource {
 public:
  explicit WavSource(const std::string& path) : file_(path, std::ios::binary) {
    char head[12];
    if (!file_.read(head, 12) || std::memcmp(head, "RIFF", 4) != 0) {
      throw std::runtime_error("Only WAV files can be read here");
    }
    char tag[4];
    uint32_t size = 0;
    while (file_.read(tag, 4) && file_.read(reinterpret_cast<char*>(&size), 4)) {
      if (std::memcmp(tag, "fmt ", 4) == 0 && size >= 16) {
        uint16_t f[8];
        file_.read(reinterpret_cast<char*>(f), 16);
        if (f[7] != 16) throw std::runtime_error("Only 16-bit WAV files");
        channels_ = f[1];
        convert_ = std::make_unique<ToSpeechRate>(f[2] | f[3] << 16, f[1]);
        size -= 16;
      } else if (std::memcmp(tag, "data", 4) == 0 && convert_) {
        left_ = size;
        return;
      }
      file_.seekg(size + (size & 1), std::ios::cur);
    }
    throw std::runtime_error("This file has no audio");
  }
  bool read(std::vector<float>& out) override {
    std::vector<int16_t> part(static_cast<size_t>(4096) * channels_);
    const size_t want = std::min<size_t>(left_, part.size() * 2);
    file_.read(reinterpret_cast<char*>(part.data()),
               static_cast<std::streamsize>(want));
    const size_t got = static_cast<size_t>(file_.gcount());
    left_ -= got;
    const size_t frames = got / 2 / channels_;
    if (frames == 0) {
      convert_->finish(out);
      return false;
    }
    std::vector<float> samples(frames * channels_);
    for (size_t i = 0; i < samples.size(); i++) samples[i] = part[i] / 32768.0f;
    convert_->add(samples.data(), frames, out);
    return true;
  }

 private:
  std::ifstream file_;
  size_t left_ = 0, channels_ = 1;
  std::unique_ptr<ToSpeechRate> convert_;
};
}  // namespace

std::unique_ptr<PcmSource> PcmSource::open(const std::string& path) {
  return std::make_unique<WavSource>(path);
}
#endif
