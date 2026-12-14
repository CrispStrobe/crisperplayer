// SPDX-License-Identifier: MIT
// The AAC decoder of Windows (Media Foundation). mfplat.dll is loaded at run
// time: Windows N editions lack it, and the other formats must still play.
#include "system_aac_backend.h"

#include <windows.h>
#include <initguid.h>
#include <mfapi.h>
#include <mferror.h>
#include <mfidl.h>
#include <mftransform.h>
#include <wrl/client.h>

#include <algorithm>
#include <cstring>
#include <mutex>

using Microsoft::WRL::ComPtr;

namespace {
// CLSID_CMSAACDecMFT, the documented Microsoft AAC decoder.
const CLSID kAacDecoder = {0x32d186a7, 0x218f, 0x4c75,
    {0x88, 0x76, 0xdd, 0x77, 0x27, 0x3a, 0x89, 0x99}};
constexpr int64_t kSecond = 10000000;  // Media Foundation counts 100 ns units.

struct Platform {
    decltype(&MFStartup) startup = nullptr;
    decltype(&MFCreateMediaType) create_type = nullptr;
    decltype(&MFCreateSample) create_sample = nullptr;
    decltype(&MFCreateMemoryBuffer) create_buffer = nullptr;
    bool ready = false;
};

const Platform& platform() {
    static Platform p;
    static std::once_flag once;
    std::call_once(once, [] {
        // Dart may call from any of its pool threads. Keeping the process'
        // multithreaded apartment alive lets all of them use the decoder.
        CO_MTA_USAGE_COOKIE cookie{};
        if (FAILED(CoIncrementMTAUsage(&cookie))) return;
        HMODULE library = LoadLibraryExW(L"mfplat.dll", nullptr,
                                         LOAD_LIBRARY_SEARCH_SYSTEM32);
        if (!library) return;
        auto find = [library](const char* name) {
            return reinterpret_cast<void*>(GetProcAddress(library, name));
        };
        p.startup = reinterpret_cast<decltype(p.startup)>(find("MFStartup"));
        p.create_type = reinterpret_cast<decltype(p.create_type)>(find("MFCreateMediaType"));
        p.create_sample = reinterpret_cast<decltype(p.create_sample)>(find("MFCreateSample"));
        p.create_buffer = reinterpret_cast<decltype(p.create_buffer)>(find("MFCreateMemoryBuffer"));
        p.ready = p.startup && p.create_type && p.create_sample && p.create_buffer &&
            SUCCEEDED(p.startup(MF_VERSION, MFSTARTUP_LITE));
    });
    return p;
}

class WindowsAac final : public crisper::SystemAac {
public:
    explicit WindowsAac(int core_rate) : core_rate_(core_rate) {}

    bool open(const std::vector<uint8_t>& config, int channels) {
        if (FAILED(CoCreateInstance(kAacDecoder, nullptr, CLSCTX_INPROC_SERVER,
                                    IID_PPV_ARGS(&decoder_)))) return false;
        ComPtr<IMFMediaType> type;
        if (FAILED(platform().create_type(&type))) return false;
        // The part of HEAACWAVEINFO after WAVEFORMATEX, then the
        // AudioSpecificConfig: raw payload, profile unspecified.
        std::vector<uint8_t> user(12, 0);
        user[2] = 0xfe;
        user.insert(user.end(), config.begin(), config.end());
        if (FAILED(type->SetGUID(MF_MT_MAJOR_TYPE, MFMediaType_Audio)) ||
            FAILED(type->SetGUID(MF_MT_SUBTYPE, MFAudioFormat_AAC)) ||
            FAILED(type->SetUINT32(MF_MT_AUDIO_SAMPLES_PER_SECOND,
                                   static_cast<UINT32>(core_rate_))) ||
            FAILED(type->SetUINT32(MF_MT_AUDIO_NUM_CHANNELS,
                                   static_cast<UINT32>(channels))) ||
            FAILED(type->SetUINT32(MF_MT_AAC_PAYLOAD_TYPE, 0)) ||
            FAILED(type->SetUINT32(MF_MT_AAC_AUDIO_PROFILE_LEVEL_INDICATION, 0xfe)) ||
            FAILED(type->SetBlob(MF_MT_USER_DATA, user.data(),
                                 static_cast<UINT32>(user.size()))) ||
            FAILED(decoder_->SetInputType(0, type.Get(), 0)) || !choose_output())
            return false;
        return SUCCEEDED(decoder_->ProcessMessage(MFT_MESSAGE_NOTIFY_BEGIN_STREAMING, 0)) &&
            SUCCEEDED(decoder_->ProcessMessage(MFT_MESSAGE_NOTIFY_START_OF_STREAM, 0));
    }

    int32_t send(const uint8_t* data, int32_t length, int64_t core_frame) override {
        ComPtr<IMFSample> sample;
        ComPtr<IMFMediaBuffer> buffer;
        BYTE* target = nullptr;
        if (FAILED(platform().create_sample(&sample)) ||
            FAILED(platform().create_buffer(static_cast<DWORD>(length), &buffer)) ||
            FAILED(buffer->Lock(&target, nullptr, nullptr))) return failed();
        std::memcpy(target, data, static_cast<size_t>(length));
        buffer->Unlock();
        const LONGLONG start = ticks(core_frame);
        if (FAILED(buffer->SetCurrentLength(static_cast<DWORD>(length))) ||
            FAILED(sample->AddBuffer(buffer.Get())) ||
            FAILED(sample->SetSampleTime(start)) ||
            FAILED(sample->SetSampleDuration(ticks(core_frame + 1024) - start)))
            return failed();
        const HRESULT result = decoder_->ProcessInput(0, sample.Get(), 0);
        if (result == MF_E_NOTACCEPTING) {
            // Output must be taken first; the caller receives before it sends
            // again, so one waiting sample is enough.
            if (waiting_) return failed();
            waiting_ = sample;
            return 0;
        }
        return SUCCEEDED(result) ? 0 : failed();
    }

    int32_t finish() override {
        finished_ = true;
        return 0;
    }

    int32_t receive(float* pcm, int32_t capacity, ca_aac_info* info, int32_t) override {
        for (;;) {
            MFT_OUTPUT_STREAM_INFO stream{};
            if (FAILED(decoder_->GetOutputStreamInfo(0, &stream))) return failed();
            ComPtr<IMFSample> sample;
            ComPtr<IMFMediaBuffer> buffer;
            const DWORD size = std::max<DWORD>(stream.cbSize, 4096 * 2 * sizeof(float));
            if (FAILED(platform().create_sample(&sample)) ||
                FAILED(platform().create_buffer(size, &buffer)) ||
                FAILED(sample->AddBuffer(buffer.Get()))) return failed();
            MFT_OUTPUT_DATA_BUFFER output{};
            output.pSample = sample.Get();
            DWORD status = 0;
            const HRESULT result = decoder_->ProcessOutput(0, 1, &output, &status);
            if (output.pEvents) output.pEvents->Release();
            if (result == MF_E_TRANSFORM_STREAM_CHANGE) {
                if (!choose_output()) return failed();
                continue;
            }
            if (result == MF_E_TRANSFORM_NEED_MORE_INPUT) {
                if (waiting_) {
                    if (FAILED(decoder_->ProcessInput(0, waiting_.Get(), 0))) return failed();
                    waiting_.Reset();
                    continue;
                }
                if (!finished_) return CA_AAC_NEED_INPUT;
                if (drained_) return CA_AAC_ENDED;
                drained_ = true;
                if (FAILED(decoder_->ProcessMessage(MFT_MESSAGE_NOTIFY_END_OF_STREAM, 0)) ||
                    FAILED(decoder_->ProcessMessage(MFT_MESSAGE_COMMAND_DRAIN, 0))) return failed();
                continue;
            }
            if (FAILED(result)) return failed();
            BYTE* source = nullptr;
            DWORD bytes = 0;
            if (FAILED(buffer->Lock(&source, nullptr, &bytes))) return failed();
            const auto frames = static_cast<int32_t>(
                bytes / (sizeof(float) * static_cast<size_t>(channels_)));
            const bool fits = frames <= capacity;
            if (fits) std::memcpy(pcm, source, bytes);
            buffer->Unlock();
            if (!fits) return CA_AAC_TOO_SMALL;
            if (frames == 0) continue;
            LONGLONG time = 0;
            int64_t first = next_;
            if (SUCCEEDED(sample->GetSampleTime(&time)) && time >= 0) {
                first = time / kSecond * rate_ +
                    (time % kSecond * rate_ + kSecond / 2) / kSecond;
            }
            *info = {first, rate_, channels_};
            next_ = first + frames;
            return frames;
        }
    }

private:
    LONGLONG ticks(int64_t frame) const {
        return frame / core_rate_ * kSecond + frame % core_rate_ * kSecond / core_rate_;
    }
    bool choose_output() {
        for (DWORD i = 0;; ++i) {
            ComPtr<IMFMediaType> type;
            if (FAILED(decoder_->GetOutputAvailableType(0, i, &type))) return false;
            GUID subtype{};
            UINT32 rate = 0, channels = 0;
            if (FAILED(type->GetGUID(MF_MT_SUBTYPE, &subtype)) ||
                subtype != MFAudioFormat_Float ||
                FAILED(type->GetUINT32(MF_MT_AUDIO_SAMPLES_PER_SECOND, &rate)) ||
                FAILED(type->GetUINT32(MF_MT_AUDIO_NUM_CHANNELS, &channels)) ||
                rate == 0 || channels < 1 || channels > 2 ||
                FAILED(decoder_->SetOutputType(0, type.Get(), 0))) continue;
            rate_ = static_cast<int>(rate);
            channels_ = static_cast<int>(channels);
            return true;
        }
    }
    int32_t failed() {
        crisper::aac_fail("Windows could not decode the AAC data");
        return CA_AAC_FAILED;
    }

    const int core_rate_;
    int rate_ = 0, channels_ = 0;
    ComPtr<IMFTransform> decoder_;
    ComPtr<IMFSample> waiting_;
    int64_t next_ = 0;
    bool finished_ = false, drained_ = false;
};
}

namespace crisper {
std::unique_ptr<SystemAac> make_system_aac(std::vector<uint8_t> config,
                                           int core_rate, int channels, bool) {
    if (!platform().ready) {
        aac_fail("This Windows has no AAC decoder. On Windows N editions, "
                 "install the Media Feature Pack");
        return nullptr;
    }
    auto decoder = std::make_unique<WindowsAac>(core_rate);
    if (decoder->open(config, channels)) return decoder;
    aac_fail("Windows has no decoder for this AAC stream");
    return nullptr;
}
}
