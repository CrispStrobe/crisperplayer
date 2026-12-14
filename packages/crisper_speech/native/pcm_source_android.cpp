// SPDX-License-Identifier: MIT
#if defined(__ANDROID__)
#include <fcntl.h>
#include <media/NdkMediaCodec.h>
#include <media/NdkMediaExtractor.h>
#include <sys/stat.h>
#include <unistd.h>

#include <cstring>
#include <stdexcept>

#include "pcm_source.h"

namespace {
class AndroidSource final : public PcmSource {
 public:
  explicit AndroidSource(const std::string& path) {
    try {
      start(path);
    } catch (...) {
      close();
      throw;
    }
  }
  ~AndroidSource() override { close(); }

  bool read(std::vector<float>& out) override {
    if (done_) return false;
    const size_t before = out.size();
    // The decoder answers within a few rounds; a hung one ends the job.
    for (int idle = 0; idle < 1000 && out.size() == before;) {
      bool moved = feed();
      AMediaCodecBufferInfo info{};
      const ssize_t i = AMediaCodec_dequeueOutputBuffer(codec_, &info, 10000);
      if (i >= 0) {
        moved = true;
        size_t size = 0;
        const uint8_t* data = AMediaCodec_getOutputBuffer(codec_, i, &size);
        if (data && info.size > 0) take(data + info.offset, info.size, out);
        AMediaCodec_releaseOutputBuffer(codec_, i, false);
        if (info.flags & AMEDIACODEC_BUFFER_FLAG_END_OF_STREAM) {
          done_ = true;
          if (convert_) convert_->finish(out);
          return false;
        }
      } else if (i == AMEDIACODEC_INFO_OUTPUT_FORMAT_CHANGED) {
        moved = true;
        AMediaFormat* format = AMediaCodec_getOutputFormat(codec_);
        use(format, out);
        AMediaFormat_delete(format);
      } else if (i != AMEDIACODEC_INFO_TRY_AGAIN_LATER &&
                 i != AMEDIACODEC_INFO_OUTPUT_BUFFERS_CHANGED) {
        throw std::runtime_error("The audio is damaged");
      }
      idle = moved ? 0 : idle + 1;
    }
    if (out.size() == before) {
      throw std::runtime_error("The audio decoder stopped responding");
    }
    return true;
  }

 private:
  void start(const std::string& path) {
    fd_ = ::open(path.c_str(), O_RDONLY | O_CLOEXEC);
    struct stat info{};
    if (fd_ < 0 || fstat(fd_, &info) != 0) {
      throw std::runtime_error("This file cannot be read");
    }
    extractor_ = AMediaExtractor_new();
    if (AMediaExtractor_setDataSourceFd(extractor_, fd_, 0, info.st_size) !=
        AMEDIA_OK) {
      throw std::runtime_error("This audio format is not supported");
    }
    const size_t tracks = AMediaExtractor_getTrackCount(extractor_);
    for (size_t i = 0; i < tracks && !codec_; i++) {
      AMediaFormat* format = AMediaExtractor_getTrackFormat(extractor_, i);
      const char* mime = nullptr;
      if (AMediaFormat_getString(format, AMEDIAFORMAT_KEY_MIME, &mime) &&
          std::strncmp(mime, "audio/", 6) == 0) {
        codec_ = AMediaCodec_createDecoderByType(mime);
        if (codec_ &&
            AMediaCodec_configure(codec_, format, nullptr, nullptr, 0) ==
                AMEDIA_OK &&
            AMediaCodec_start(codec_) == AMEDIA_OK) {
          AMediaExtractor_selectTrack(extractor_, i);
          std::vector<float> none;
          use(format, none);
        } else {
          AMediaFormat_delete(format);
          throw std::runtime_error("This audio format is not supported");
        }
      }
      AMediaFormat_delete(format);
    }
    if (!codec_) throw std::runtime_error("This file has no audio");
  }

  void use(AMediaFormat* format, std::vector<float>& out) {
    int32_t rate = 0, channels = 0, encoding = 2;
    if (!AMediaFormat_getInt32(format, AMEDIAFORMAT_KEY_SAMPLE_RATE, &rate) ||
        !AMediaFormat_getInt32(format, AMEDIAFORMAT_KEY_CHANNEL_COUNT,
                               &channels)) {
      return;
    }
    AMediaFormat_getInt32(format, "pcm-encoding", &encoding);
    if (encoding != 2 && encoding != 4) {  // 16-bit, float
      encoding = 2;
    }
    floats_ = encoding == 4;
    if (convert_ && convert_->matches(rate, channels)) return;
    if (convert_) convert_->finish(out);
    convert_ = std::make_unique<ToSpeechRate>(rate, channels);
    channels_ = channels;
  }

  bool feed() {
    if (fed_) return false;
    const ssize_t i = AMediaCodec_dequeueInputBuffer(codec_, 0);
    if (i < 0) return false;
    size_t size = 0;
    uint8_t* data = AMediaCodec_getInputBuffer(codec_, i, &size);
    const ssize_t count =
        data ? AMediaExtractor_readSampleData(extractor_, data, size) : -1;
    if (count < 0) {
      fed_ = true;
      AMediaCodec_queueInputBuffer(codec_, i, 0, 0, 0,
                                   AMEDIACODEC_BUFFER_FLAG_END_OF_STREAM);
    } else {
      AMediaCodec_queueInputBuffer(codec_, i, 0, count,
                                   AMediaExtractor_getSampleTime(extractor_),
                                   0);
      AMediaExtractor_advance(extractor_);
    }
    return true;
  }

  void take(const uint8_t* data, int32_t size, std::vector<float>& out) {
    if (!convert_) throw std::runtime_error("Unknown audio format");
    const size_t count = static_cast<size_t>(size) / (floats_ ? 4 : 2);
    samples_.resize(count);
    if (floats_) {
      std::memcpy(samples_.data(), data, count * 4);
    } else {
      for (size_t i = 0; i < count; i++) {
        int16_t value;
        std::memcpy(&value, data + i * 2, 2);
        samples_[i] = static_cast<float>(value) / 32768.0f;
      }
    }
    convert_->add(samples_.data(), count / static_cast<size_t>(channels_), out);
  }

  void close() {
    if (codec_) {
      AMediaCodec_stop(codec_);
      AMediaCodec_delete(codec_);
      codec_ = nullptr;
    }
    if (extractor_) AMediaExtractor_delete(extractor_);
    extractor_ = nullptr;
    if (fd_ >= 0) ::close(fd_);
    fd_ = -1;
  }

  int fd_ = -1, channels_ = 1;
  bool fed_ = false, done_ = false, floats_ = false;
  AMediaExtractor* extractor_ = nullptr;
  AMediaCodec* codec_ = nullptr;
  std::unique_ptr<ToSpeechRate> convert_;
  std::vector<float> samples_;
};
}  // namespace

std::unique_ptr<PcmSource> PcmSource::open(const std::string& path) {
  return std::make_unique<AndroidSource>(path);
}
#endif
