// SPDX-License-Identifier: MIT
// Packet-at-a-time Vorbis and Opus decoding for Ogg streams and files. Dart
// reads the Ogg pages and hands over one packet per call.
#include "glint_bridge.h"
#include "vendor/glint/src/opus_ms_decoder.hpp"
// Glint's per-packet Vorbis decoder and setup parser live in an unnamed
// namespace of this file, behind its whole-file decode_ogg(). Including the
// unmodified source makes them reachable from this translation unit only;
// glint.cmake therefore does not compile vorbis_decoder.cpp on its own.
#include "vendor/glint/src/vorbis_decoder.cpp"

#include <algorithm>
#include <cmath>
#include <cstring>
#include <memory>
#include <new>

namespace glint {
namespace vorbis {
namespace {

struct Stream {
    Setup setup;
    std::unique_ptr<AudioDecoder> decoder;
    std::vector<std::vector<float>> out;

    void restart() {
        decoder = std::make_unique<AudioDecoder>(setup);
        out.assign(setup.id.channels, {});
    }
};

bool header(const uint8_t* packet, int32_t length, uint8_t type) {
    return packet && length >= 7 && packet[0] == type &&
           std::memcmp(packet + 1, "vorbis", 6) == 0;
}

}  // namespace
}  // namespace vorbis
}  // namespace glint

namespace {
bool finite(const float* pcm, int64_t samples) {
    for (int64_t i = 0; i < samples; ++i)
        if (!std::isfinite(pcm[i])) return false;
    return true;
}
}  // namespace

extern "C" void* ca_glint_vorbis_create(const uint8_t* identification,
    int32_t identification_length, const uint8_t* setup, int32_t setup_length,
    ca_glint_ogg_info* info) {
    using namespace glint::vorbis;
    if (info) *info = {};
    if (!info || !header(identification, identification_length, 0x01) ||
        !header(setup, setup_length, 0x05))
        return nullptr;
    try {
        auto s = std::make_unique<Stream>();
        s->setup.id = parse_id_header(identification,
            static_cast<size_t>(identification_length));
        const IdHeader& id = s->setup.id;
        if (!id.valid || id.channels < 1 || id.channels > CA_GLINT_OGG_CHANNELS ||
            id.sample_rate < 1000 || id.sample_rate > 384000 ||
            id.blocksize1 > CA_GLINT_VORBIS_BLOCK)
            return nullptr;
        BitReader bits(setup + 7, static_cast<size_t>(setup_length - 7));
        if (parse_setup(bits, s->setup, id.channels) != 0) return nullptr;
        s->restart();
        *info = {static_cast<int32_t>(id.sample_rate), id.channels,
                 id.blocksize1 / 2};
        return s.release();
    } catch (...) {
        return nullptr;
    }
}

extern "C" void ca_glint_vorbis_destroy(void* context) {
    delete static_cast<glint::vorbis::Stream*>(context);
}

extern "C" int32_t ca_glint_vorbis_restart(void* context) {
    if (!context) return -1;
    try {
        static_cast<glint::vorbis::Stream*>(context)->restart();
        return 0;
    } catch (...) {
        return -1;
    }
}

extern "C" int32_t ca_glint_vorbis_decode(void* context, const uint8_t* packet,
    int32_t length, float* pcm, int32_t max_frames) {
    auto* s = static_cast<glint::vorbis::Stream*>(context);
    if (!s || !packet || length <= 0 || !pcm || max_frames <= 0) return -1;
    try {
        const int channels = s->setup.id.channels;
        for (auto& channel : s->out) channel.clear();
        if (s->decoder->decode_packet(packet, static_cast<size_t>(length),
                                      s->out) != 0)
            return -1;
        size_t frames = s->out[0].size();
        for (int c = 1; c < channels; ++c)
            frames = std::min(frames, s->out[c].size());
        if (frames > static_cast<size_t>(max_frames)) return -2;
        for (size_t i = 0; i < frames; ++i)
            for (int c = 0; c < channels; ++c)
                pcm[i * channels + c] = s->out[c][i];
        if (!finite(pcm, static_cast<int64_t>(frames) * channels)) return -5;
        return static_cast<int32_t>(frames);
    } catch (...) {
        return -6;
    }
}

namespace {
// Opus of any layout the Ogg mapping allows: one stream for mono and stereo
// (family 0), up to eight channels of several streams (family 1).
struct OpusStream {
    glint::opus::OpusMsDecoder decoder;
    int channels = 0, streams = 0, coupled = 0;
    uint8_t mapping[8] = {};

    bool start() {
        return decoder.init(channels, streams, coupled, mapping, 48000) == 0;
    }
};
}  // namespace

extern "C" void* ca_glint_opus_create(int32_t channels, int32_t streams,
    int32_t coupled, const uint8_t* mapping) {
    if (channels < 1 || channels > CA_GLINT_OGG_CHANNELS || streams < 1 ||
        coupled < 0 || coupled > streams || streams + coupled > 255 || !mapping)
        return nullptr;
    try {
        auto s = std::make_unique<OpusStream>();
        s->channels = channels;
        s->streams = streams;
        s->coupled = coupled;
        std::memcpy(s->mapping, mapping, static_cast<size_t>(channels));
        if (!s->start()) return nullptr;
        return s.release();
    } catch (...) {
        return nullptr;
    }
}

extern "C" void ca_glint_opus_destroy(void* context) {
    delete static_cast<OpusStream*>(context);
}

extern "C" int32_t ca_glint_opus_decode(void* context, const uint8_t* packet,
    int32_t length, float* pcm, int32_t max_frames) {
    auto* s = static_cast<OpusStream*>(context);
    if (!s || !packet || length <= 0 || length > 1275 * 48 * 255 || !pcm ||
        max_frames <= 0)
        return -1;
    try {
        const int frames = s->decoder.decode(packet, length, pcm, max_frames);
        if (frames < 0) return frames;
        if (!finite(pcm, static_cast<int64_t>(frames) * s->channels)) return -5;
        return frames;
    } catch (...) {
        return -6;
    }
}

extern "C" int32_t ca_glint_opus_restart(void* context) {
    auto* s = static_cast<OpusStream*>(context);
    if (!s) return -1;
    try {
        return s->start() ? 0 : -1;
    } catch (...) {
        return -1;
    }
}
