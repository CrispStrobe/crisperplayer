// SPDX-License-Identifier: MIT
// AAC through the decoder of the operating system. This library contains no
// AAC implementation: Windows uses Media Foundation, Linux an installed
// GStreamer plugin, and the macOS host build (tests only) AudioToolbox.
#ifndef CRISPER_SYSTEM_AAC_H
#define CRISPER_SYSTEM_AAC_H
#include <stdint.h>
#if defined(_WIN32)
#define CA_AAC_EXPORT __declspec(dllexport)
#else
#define CA_AAC_EXPORT __attribute__((visibility("default")))
#endif
#ifdef __cplusplus
extern "C" {
#endif

enum {
    CA_AAC_NEED_INPUT = 0,
    CA_AAC_ENDED = -1,
    CA_AAC_FAILED = -2,
    CA_AAC_TOO_SMALL = -3,
};

typedef struct ca_aac_info {
    int64_t first_frame;  // position of the PCM, in output frames
    int32_t sample_rate;  // output rate: twice the core rate with SBR
    int32_t channels;
} ca_aac_info;

// config is an MPEG-4 AudioSpecificConfig. core_rate and channels repeat what
// it says about the AAC-LC core; sbr tells whether it signals HE-AAC.
// Returns NULL on failure, with ca_aac_error() saying why.
CA_AAC_EXPORT void* ca_aac_create(const uint8_t* config, int32_t config_length,
    int32_t core_rate, int32_t channels, int32_t sbr);
CA_AAC_EXPORT void ca_aac_destroy(void* context);
// One raw access unit (no ADTS header), starting at core_frame.
// Returns 0, or CA_AAC_FAILED.
CA_AAC_EXPORT int32_t ca_aac_send(void* context, const uint8_t* data,
    int32_t length, int64_t core_frame);
// No more input: the rest can be received.
CA_AAC_EXPORT int32_t ca_aac_finish(void* context);
// Copies the next decoded block (interleaved floats). Returns its frames, or
// one of the codes above. With wait != 0 an asynchronous decoder is given
// time to answer before CA_AAC_NEED_INPUT is returned.
CA_AAC_EXPORT int32_t ca_aac_receive(void* context, float* pcm,
    int32_t capacity_frames, ca_aac_info* info, int32_t wait);
// The reason of the last failure on this thread; never NULL.
CA_AAC_EXPORT const char* ca_aac_error(void);
#ifdef __cplusplus
}
#endif
#endif
