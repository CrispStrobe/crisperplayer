// SPDX-License-Identifier: MIT
// Small bounded-frame ABI over the pinned Glint decoder subset.
#ifndef CRISPER_GLINT_BRIDGE_H
#define CRISPER_GLINT_BRIDGE_H
#include <stdint.h>
#if defined(_WIN32)
#define CA_GLINT_EXPORT __declspec(dllexport)
#else
#define CA_GLINT_EXPORT __attribute__((visibility("default")))
#endif
#ifdef __cplusplus
extern "C" {
#endif
typedef struct ca_glint_frame_info {
    int32_t sample_rate;
    int32_t channels;
    int32_t samples;
    int32_t frame_bytes;
} ca_glint_frame_info;

// codec: 1 = MPEG Layer III, the only one. Returns NULL on failure.
CA_GLINT_EXPORT void* ca_glint_create(int32_t codec);
CA_GLINT_EXPORT void ca_glint_destroy(void* context);
// Exactly one complete compressed frame. The caller supplies room for
// 1152*2 floats. Returns PCM frames, 0 for MP3 reservoir warmup, or <0.
// packet_index is the absolute stream packet ordinal, including on seek.
CA_GLINT_EXPORT int32_t ca_glint_decode(void* context, const uint8_t* data,
    int32_t length, float* pcm, ca_glint_frame_info* info, int64_t packet_index);

typedef struct ca_glint_flac_info {
    int64_t first_frame;
    int32_t frames;
    int32_t encoded_bytes;
} ca_glint_flac_info;
// STREAMINFO is exactly 34 bytes. Input contains at most one bounded window;
// decode returns the consumed byte count for the first CRC-validated frame.
CA_GLINT_EXPORT int32_t ca_glint_flac_frame_info(const uint8_t* streaminfo,
    const uint8_t* data, int32_t length, ca_glint_flac_info* info);
CA_GLINT_EXPORT int32_t ca_glint_flac_decode(const uint8_t* streaminfo,
    const uint8_t* data, int32_t length, float* pcm, int32_t pcm_samples,
    ca_glint_flac_info* info);

// Ogg Vorbis and Opus, one packet per call; Dart reads the Ogg pages.
#define CA_GLINT_OGG_CHANNELS 8
// Largest Vorbis block; a packet yields at most half of it per channel.
#define CA_GLINT_VORBIS_BLOCK 8192
// Opus packets last at most 120 ms: 5760 frames at 48 kHz.
#define CA_GLINT_OPUS_FRAMES 5760
typedef struct ca_glint_ogg_info {
    int32_t sample_rate;
    int32_t channels;
    int32_t max_frames;
} ca_glint_ogg_info;

// The identification and setup header packets; the comment header is not
// needed. Returns NULL for an invalid or unsupported stream.
CA_GLINT_EXPORT void* ca_glint_vorbis_create(const uint8_t* identification,
    int32_t identification_length, const uint8_t* setup, int32_t setup_length,
    ca_glint_ogg_info* info);
CA_GLINT_EXPORT void ca_glint_vorbis_destroy(void* context);
// Forgets the overlap: after a seek, the next packet yields no audio.
CA_GLINT_EXPORT int32_t ca_glint_vorbis_restart(void* context);
// Interleaved frames finished by this packet (0 for the first after a
// restart), or <0 for a corrupt packet.
CA_GLINT_EXPORT int32_t ca_glint_vorbis_decode(void* context,
    const uint8_t* packet, int32_t length, float* pcm, int32_t max_frames);

// Opus at 48 kHz in the Ogg channel layout: `streams` elementary streams,
// `coupled` of them stereo, and `mapping[channels]` placing their channels
// (RFC 7845; mono or stereo is one stream with mapping {0} or {0, 1}).
CA_GLINT_EXPORT void* ca_glint_opus_create(int32_t channels, int32_t streams,
    int32_t coupled, const uint8_t* mapping);
CA_GLINT_EXPORT void ca_glint_opus_destroy(void* context);
CA_GLINT_EXPORT int32_t ca_glint_opus_restart(void* context);
// Interleaved frames of all channels, or <0 for a corrupt packet.
CA_GLINT_EXPORT int32_t ca_glint_opus_decode(void* context,
    const uint8_t* packet, int32_t length, float* pcm, int32_t max_frames);
#ifdef __cplusplus
}
#endif
#endif
