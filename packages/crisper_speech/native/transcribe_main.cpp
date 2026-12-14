// SPDX-License-Identifier: MIT
// Test program, not part of the apps: transcribe MODEL AUDIO [LANGUAGE], or
// transcribe --embed MODEL QUESTION TEXT... (prints how close each text is).
#include <dlfcn.h>

#include <cstdio>
#include <cstring>

#include "crisper_speech.h"

static int embed(const char* model, int count, char** texts) {
  crisper_speech_job job{};
  int32_t dim = 0;
  char* error = nullptr;
  float* vectors = crisper_embed(model, texts, count, 2, &job, &dim, &error);
  if (!vectors) {
    std::printf("%s\n", error ? error : "out of memory");
    crisper_speech_free(error);
    return 1;
  }
  for (int i = 1; i < count; i++) {
    float sum = 0;
    for (int k = 0; k < dim; k++) sum += vectors[k] * vectors[i * dim + k];
    std::printf("%.4f %s\n", sum, texts[i]);
  }
  crisper_speech_free(vectors);
  return 0;
}

int main(int argc, char** argv) {
  if (argc > 4 && !std::strcmp(argv[1], "--embed")) {
    return embed(argv[2], argc - 3, argv + 3);
  }
  if (argc < 3) return 2;
#if defined(__ANDROID__)
  // An app has these threads; a bare program must start them, or the decoder
  // service cannot answer.
  if (void* binder = dlopen("libbinder_ndk.so", RTLD_NOW)) {
    if (void* start = dlsym(binder, "ABinderProcess_startThreadPool")) {
      reinterpret_cast<void (*)()>(start)();
    }
  }
#endif
  crisper_speech_job job{};
  char* text = crisper_speech_transcribe(argv[1], argv[2],
                                         argc > 3 ? argv[3] : "auto", 2, &job);
  std::printf("%s\n%d ms\n", text ? text : "out of memory", job.progress_ms);
  crisper_speech_free(text);
  return 0;
}
