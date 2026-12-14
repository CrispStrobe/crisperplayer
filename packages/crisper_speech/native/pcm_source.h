// SPDX-License-Identifier: MIT
#pragma once
#include <cstddef>
#include <cstdint>
#include <memory>
#include <string>
#include <vector>

// An audio file as 16 kHz mono, decoded by the operating system.
class PcmSource {
 public:
  static constexpr int kRate = 16000;
  virtual ~PcmSource() = default;
  // Appends to `out`; false at the end. Throws std::runtime_error.
  virtual bool read(std::vector<float>& out) = 0;
  static std::unique_ptr<PcmSource> open(const std::string& path);
};

// Averages interleaved channels and resamples to 16 kHz (windowed sinc).
class ToSpeechRate {
 public:
  ToSpeechRate(int rate, int channels);
  bool matches(int rate, int channels) const {
    return rate == rate_ && channels == channels_;
  }
  void add(const float* frames, size_t count, std::vector<float>& out);
  void finish(std::vector<float>& out);

 private:
  void drain(std::vector<float>& out);
  int rate_, channels_, up_, down_, half_;
  std::vector<float> table_;  // up_ phases of 2 * half_ taps
  std::vector<float> in_;
  int64_t base_ = 0, next_ = 0, total_ = 0;
};
