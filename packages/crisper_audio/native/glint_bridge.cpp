// SPDX-License-Identifier: MIT
#include "glint_bridge.h"
#include "vendor/glint/src/mp3_decoder.hpp"
#include "vendor/glint/src/flac_decoder.hpp"
#include <cmath>
#include <memory>
#include <mutex>
#include <new>

namespace {
struct Context {
    glint::mp3::Mp3Decoder mp3;
};
std::once_flag tables_ready;

void initialize_tables() {
    // Upstream Huffman/window tables use plain first-use booleans. Initialize
    // them before any playback/probe isolate can concurrently enter a decoder.
    glint::mp3::Mp3Decoder mp3;
    mp3.init();
}
}

extern "C" void* ca_glint_create(int32_t codec) {
    if (codec != 1) return nullptr;
    try {
        std::call_once(tables_ready, initialize_tables);
        auto c = std::make_unique<Context>();
        c->mp3.init();
        return c.release();
    } catch (...) {
        return nullptr;
    }
}

extern "C" void ca_glint_destroy(void* context) {
    delete static_cast<Context*>(context);
}

extern "C" int32_t ca_glint_decode(void* context, const uint8_t* data,
    int32_t length, float* pcm, ca_glint_frame_info* info, int64_t packet_index) {
    if (info) *info = {};
    if (!context || !data || !pcm || !info || length <= 0 ||
        length > 8191 || packet_index < 0) return -1;
    auto* c = static_cast<Context*>(context);
    try {
        glint::mp3::Mp3FrameInfo f{};
        if (glint::mp3::mp3_frame_info(data, length, &f) < 0 ||
            f.frame_bytes != length) return -1;
        const int frames = c->mp3.decode_frame(data, length, pcm, &f);
        *info = {f.sample_rate, f.channels, f.samples, f.frame_bytes};
        if (frames < 0) return frames;
        if (info->channels < 1 || info->channels > 2 || frames > 1152)
            return -1;
        for (int i = 0; i < frames * info->channels; ++i)
            if (!std::isfinite(pcm[i])) return -5;
        return frames;
    } catch (...) {
        return -6;
    }
}

extern "C" int32_t ca_glint_flac_frame_info(const uint8_t* streaminfo,
    const uint8_t* data, int32_t length, ca_glint_flac_info* info) {
    if (info) *info = {};
    if (!streaminfo || !data || !info || length < 6 || length > 2 * 1024 * 1024)
        return -1;
    try {
        glint::flac::StreamInfo si;
        glint::flac::DecodedFrameInfo fi;
        if (glint::flac::parse_streaminfo(streaminfo, 34, si) < 0 ||
            glint::flac::frame_info(data, static_cast<size_t>(length), si, fi) < 0)
            return -1;
        *info = {static_cast<int64_t>(fi.first_sample), fi.samples, 0};
        return 0;
    } catch (...) {
        return -1;
    }
}

extern "C" int32_t ca_glint_flac_decode(const uint8_t* streaminfo,
    const uint8_t* data, int32_t length, float* pcm, int32_t pcm_samples,
    ca_glint_flac_info* info) {
    if (info) *info = {};
    if (!streaminfo || !data || !pcm || !info || length < 6 ||
        length > 2 * 1024 * 1024 || pcm_samples <= 0 || pcm_samples > 65535 * 2)
        return -1;
    try {
        glint::flac::StreamInfo si;
        glint::flac::DecodedFrameInfo fi;
        if (glint::flac::parse_streaminfo(streaminfo, 34, si) < 0) return -1;
        const int frames = glint::flac::decode_one_frame(data,
            static_cast<size_t>(length), si, pcm, static_cast<size_t>(pcm_samples), fi);
        if (frames < 0) return frames;
        *info = {static_cast<int64_t>(fi.first_sample), fi.samples,
                 static_cast<int32_t>(fi.encoded_bytes)};
        return frames;
    } catch (...) {
        return -1;
    }
}
