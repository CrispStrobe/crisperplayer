// SPDX-License-Identifier: MIT
#include "pcm_source.h"

#include <algorithm>
#include <cmath>
#include <numeric>
#include <stdexcept>

ToSpeechRate::ToSpeechRate(int rate, int channels)
    : rate_(rate), channels_(channels) {
  if (rate < 1000 || rate > 768000 || channels < 1 || channels > 32) {
    throw std::runtime_error("Unsupported audio format");
  }
  const int g = std::gcd(rate, PcmSource::kRate);
  up_ = PcmSource::kRate / g;
  down_ = rate / g;
  if (up_ == down_) return;
  const double cutoff =
      0.94 * std::min(1.0, static_cast<double>(PcmSource::kRate) / rate);
  half_ = static_cast<int>(std::ceil(16 / cutoff));
  constexpr double pi = 3.14159265358979323846;
  table_.resize(static_cast<size_t>(up_) * 2 * half_);
  for (int phase = 0; phase < up_; phase++) {
    float* taps = &table_[static_cast<size_t>(phase) * 2 * half_];
    double sum = 0;
    for (int i = 0; i < 2 * half_; i++) {
      // Input sample i lies this far from the output sample.
      const double x = i - (half_ - 1) - static_cast<double>(phase) / up_;
      const double s = x == 0 ? cutoff : std::sin(pi * cutoff * x) / (pi * x);
      const double w = std::abs(x) >= half_
                           ? 0
                           : 0.5 + 0.5 * std::cos(pi * x / half_);
      taps[i] = static_cast<float>(s * w);
      sum += s * w;
    }
    for (int i = 0; i < 2 * half_; i++) {
      taps[i] = static_cast<float>(taps[i] / sum);
    }
  }
  in_.assign(half_ - 1, 0.0f);  // silence before the first sample
  base_ = -(half_ - 1);
}

void ToSpeechRate::add(const float* frames, size_t count,
                       std::vector<float>& out) {
  std::vector<float>& to = up_ == down_ ? out : in_;
  for (size_t i = 0; i < count; i++) {
    float sum = 0;
    for (int c = 0; c < channels_; c++) sum += *frames++;
    to.push_back(sum / static_cast<float>(channels_));
  }
  total_ += static_cast<int64_t>(count);
  if (up_ != down_) drain(out);
}

void ToSpeechRate::drain(std::vector<float>& out) {
  while (true) {
    const int64_t at = next_ * down_ / up_;
    const int phase = static_cast<int>(next_ * down_ % up_);
    const int64_t first = at - (half_ - 1) - base_;
    if (first + 2 * half_ > static_cast<int64_t>(in_.size())) break;
    const float* taps = &table_[static_cast<size_t>(phase) * 2 * half_];
    const float* x = &in_[static_cast<size_t>(first)];
    float sum = 0;
    for (int i = 0; i < 2 * half_; i++) sum += taps[i] * x[i];
    out.push_back(sum);
    next_++;
  }
  const int64_t keep = next_ * down_ / up_ - (half_ - 1);
  if (keep - base_ > 65536) {
    in_.erase(in_.begin(), in_.begin() + static_cast<ptrdiff_t>(keep - base_));
    base_ = keep;
  }
}

void ToSpeechRate::finish(std::vector<float>& out) {
  if (up_ == down_) return;
  const size_t before = out.size();
  const int64_t done = next_;
  in_.insert(in_.end(), 2 * half_, 0.0f);
  drain(out);
  const int64_t wanted = total_ * up_ / down_ - done;
  if (static_cast<int64_t>(out.size() - before) > wanted) {
    out.resize(before + static_cast<size_t>(std::max<int64_t>(wanted, 0)));
  }
}
