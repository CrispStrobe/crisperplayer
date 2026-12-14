// SPDX-License-Identifier: MIT
// AudioToolbox, for the macOS host build that runs the package tests. The
// macOS and iOS apps play through AVFoundation and do not use this library.
#include "system_aac_backend.h"

#include <AudioToolbox/AudioToolbox.h>
#include <deque>
#include <utility>

namespace {
constexpr OSStatus kNoInput = 'wait';

class AppleAac final : public crisper::SystemAac {
public:
    AppleAac(int core_rate, int channels, bool sbr)
        // A mono core with SBR may carry parametric stereo (HE-AAC v2).
        : scale_(sbr ? 2 : 1), rate_(core_rate * scale_),
          channels_(sbr ? 2 : channels) {
        AudioStreamBasicDescription in{};
        in.mSampleRate = rate_;
        in.mFormatID = !sbr ? kAudioFormatMPEG4AAC
            : channels == 1 ? kAudioFormatMPEG4AAC_HE_V2 : kAudioFormatMPEG4AAC_HE;
        in.mFramesPerPacket = static_cast<UInt32>(1024 * scale_);
        in.mChannelsPerFrame = static_cast<UInt32>(channels_);
        AudioStreamBasicDescription out{};
        out.mSampleRate = rate_;
        out.mFormatID = kAudioFormatLinearPCM;
        out.mFormatFlags = kAudioFormatFlagsNativeFloatPacked;
        out.mFramesPerPacket = 1;
        out.mChannelsPerFrame = static_cast<UInt32>(channels_);
        out.mBitsPerChannel = 32;
        out.mBytesPerFrame = out.mBytesPerPacket = static_cast<UInt32>(4 * channels_);
        if (AudioConverterNew(&in, &out, &converter_) != noErr) converter_ = nullptr;
    }
    ~AppleAac() override {
        if (converter_) AudioConverterDispose(converter_);
    }
    bool ok() const { return converter_ != nullptr; }

    int32_t send(const uint8_t* data, int32_t length, int64_t core_frame) override {
        queue_.push_back({{data, data + length}, core_frame * scale_});
        return 0;
    }
    int32_t finish() override {
        finished_ = true;
        return 0;
    }
    int32_t receive(float* pcm, int32_t capacity, ca_aac_info* info, int32_t) override {
        const UInt32 packet = static_cast<UInt32>(1024 * scale_);
        if (capacity < static_cast<int32_t>(packet)) return CA_AAC_TOO_SMALL;
        if (queue_.empty() && !finished_) return CA_AAC_NEED_INPUT;
        UInt32 frames = packet;
        AudioBufferList list{};
        list.mNumberBuffers = 1;
        list.mBuffers[0].mNumberChannels = static_cast<UInt32>(channels_);
        list.mBuffers[0].mDataByteSize = frames * 4 * static_cast<UInt32>(channels_);
        list.mBuffers[0].mData = pcm;
        const OSStatus status = AudioConverterFillComplexBuffer(
            converter_, &AppleAac::input, this, &frames, &list, nullptr);
        if (status != noErr && status != kNoInput) {
            crisper::aac_fail("AudioToolbox could not decode the AAC data");
            return CA_AAC_FAILED;
        }
        if (frames == 0) return finished_ ? CA_AAC_ENDED : CA_AAC_NEED_INPUT;
        // Each packet yields one block, so the packet tells its position.
        *info = {current_.first_frame, rate_, channels_};
        return static_cast<int32_t>(frames);
    }

private:
    static OSStatus input(AudioConverterRef, UInt32* packets, AudioBufferList* data,
                          AudioStreamPacketDescription** description, void* user) {
        auto* self = static_cast<AppleAac*>(user);
        if (self->queue_.empty()) {
            *packets = 0;
            return self->finished_ ? noErr : kNoInput;
        }
        self->current_ = std::move(self->queue_.front());
        self->queue_.pop_front();
        *packets = 1;
        data->mBuffers[0].mData = self->current_.data.data();
        data->mBuffers[0].mDataByteSize = static_cast<UInt32>(self->current_.data.size());
        data->mBuffers[0].mNumberChannels = static_cast<UInt32>(self->channels_);
        self->description_ = {0, 0, static_cast<UInt32>(self->current_.data.size())};
        if (description) *description = &self->description_;
        return noErr;
    }

    const int scale_, rate_, channels_;
    AudioConverterRef converter_ = nullptr;
    struct Packet {
        std::vector<uint8_t> data;
        int64_t first_frame = 0;
    };
    std::deque<Packet> queue_;
    Packet current_;
    AudioStreamPacketDescription description_{};
    bool finished_ = false;
};
}

namespace crisper {
std::unique_ptr<SystemAac> make_system_aac(std::vector<uint8_t>, int core_rate,
                                           int channels, bool sbr) {
    auto decoder = std::make_unique<AppleAac>(core_rate, channels, sbr);
    if (decoder->ok()) return decoder;
    aac_fail("AudioToolbox has no decoder for this AAC stream");
    return nullptr;
}
}
