// SPDX-License-Identifier: MIT
#if defined(__APPLE__)
#include <AudioToolbox/AudioToolbox.h>

#include <stdexcept>

#include "pcm_source.h"

namespace {
class AppleSource final : public PcmSource {
 public:
  explicit AppleSource(const std::string& path) {
    CFURLRef url = CFURLCreateFromFileSystemRepresentation(
        nullptr, reinterpret_cast<const UInt8*>(path.data()),
        static_cast<CFIndex>(path.size()), false);
    const OSStatus opened = url ? ExtAudioFileOpenURL(url, &file_) : -1;
    if (url) CFRelease(url);
    if (opened != noErr) throw std::runtime_error("This file cannot be read");
    AudioStreamBasicDescription in{};
    UInt32 size = sizeof in;
    if (ExtAudioFileGetProperty(file_, kExtAudioFileProperty_FileDataFormat,
                                &size, &in) != noErr ||
        in.mChannelsPerFrame < 1 || in.mSampleRate < 1000) {
      fail("Unknown audio format");
    }
    channels_ = in.mChannelsPerFrame;
    AudioStreamBasicDescription out{};
    out.mSampleRate = in.mSampleRate;
    out.mFormatID = kAudioFormatLinearPCM;
    out.mFormatFlags = kAudioFormatFlagsNativeFloatPacked;
    out.mChannelsPerFrame = channels_;
    out.mBitsPerChannel = 32;
    out.mFramesPerPacket = 1;
    out.mBytesPerFrame = out.mBytesPerPacket = 4 * channels_;
    if (ExtAudioFileSetProperty(file_, kExtAudioFileProperty_ClientDataFormat,
                                sizeof out, &out) != noErr) {
      fail("This audio format is not supported");
    }
    convert_ = std::make_unique<ToSpeechRate>(static_cast<int>(in.mSampleRate),
                                              static_cast<int>(channels_));
    buffer_.resize(static_cast<size_t>(kFrames) * channels_);
  }
  ~AppleSource() override {
    if (file_) ExtAudioFileDispose(file_);
  }

  bool read(std::vector<float>& out) override {
    if (done_) return false;
    AudioBufferList list;
    list.mNumberBuffers = 1;
    list.mBuffers[0].mNumberChannels = channels_;
    list.mBuffers[0].mDataByteSize =
        static_cast<UInt32>(buffer_.size() * sizeof(float));
    list.mBuffers[0].mData = buffer_.data();
    UInt32 frames = kFrames;
    if (ExtAudioFileRead(file_, &frames, &list) != noErr) {
      throw std::runtime_error("The audio is damaged");
    }
    if (frames == 0) {
      done_ = true;
      convert_->finish(out);
      return false;
    }
    convert_->add(buffer_.data(), frames, out);
    return true;
  }

 private:
  [[noreturn]] void fail(const char* why) {
    ExtAudioFileDispose(file_);
    file_ = nullptr;
    throw std::runtime_error(why);
  }
  static constexpr UInt32 kFrames = 8192;
  ExtAudioFileRef file_ = nullptr;
  UInt32 channels_ = 0;
  bool done_ = false;
  std::unique_ptr<ToSpeechRate> convert_;
  std::vector<float> buffer_;
};
}  // namespace

std::unique_ptr<PcmSource> PcmSource::open(const std::string& path) {
  return std::make_unique<AppleSource>(path);
}
#endif
