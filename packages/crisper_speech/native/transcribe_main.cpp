// SPDX-License-Identifier: MIT
// Test program: transcribe MODEL AUDIO [LANGUAGE]. Not part of the apps.
#include <dlfcn.h>

#include <cstdio>

#include "crisper_speech.h"

int main(int argc, char** argv) {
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
