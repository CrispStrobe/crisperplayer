// SPDX-License-Identifier: MIT
// Transcribes one audio file on this device with CrispASR's Whisper core.
#pragma once
#include <stdint.h>

#if defined(_WIN32)
#define CRISPER_SPEECH_API __declspec(dllexport)
#else
#define CRISPER_SPEECH_API __attribute__((visibility("default"), used))
#endif

#ifdef __cplusplus
extern "C" {
#endif

// Shared with another thread while a transcription runs.
typedef struct {
  int32_t cancel;       // set to 1 to stop
  int32_t progress_ms;  // how much of the file is done
} crisper_speech_job;

// Blocks until done. Returns UTF-8 JSON in the layout of CrispASR's `-oj`
// output, {"error": "..."} on failure or {"cancelled": true}. Free it with
// crisper_speech_free. `language` is "auto" or a code such as "en".
CRISPER_SPEECH_API char* crisper_speech_transcribe(const char* model,
                                                   const char* audio,
                                                   const char* language,
                                                   int32_t threads,
                                                   crisper_speech_job* job);
CRISPER_SPEECH_API void crisper_speech_free(void* memory);

// Turns `count` texts into vectors of length 1, so that texts of similar
// meaning lie close together. `model` is a BERT or XLM-RoBERTa GGUF file by
// CrispEmbed. Returns count * *dim floats, or null and *error. `progress_ms`
// counts finished texts. Free both results with crisper_speech_free.
CRISPER_SPEECH_API float* crisper_embed(const char* model,
                                        const char* const* texts, int32_t count,
                                        int32_t threads,
                                        crisper_speech_job* job, int32_t* dim,
                                        char** error);

#ifdef __cplusplus
}
#endif
