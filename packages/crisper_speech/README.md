# crisper_speech

Transcribes an audio file on the phone itself: the Whisper core of
[CrispASR](https://github.com/CrispStrobe/CrispASR) 0.8.59 behind one blocking
C function (`native/crisper_speech.h`), called from a Dart isolate.

- **Sources:** `native/vendor/crispasr` is an unmodified subset of CrispASR
  commit `c7c452ce549859b03a99a17f300c39f36d64f638` and its `ggml` submodule
  (`b2c04a757044b418009c9ec7b36485429f0b714e`), both MIT. It holds the files the
  Whisper model needs on a CPU, and nothing else. `native/generated` replaces the
  one header that ggml's own build would generate.
- **Audio** is decoded by the system (AudioToolbox, Android NDK media) and
  converted to 16 kHz mono here. Other hosts read 16-bit WAV, for tests.
- **Memory:** a long file is transcribed in parts of five minutes. A sentence
  cut off at the end of a part is heard again in the next one.
- **Size:** about 1.3 MB per processor type. No model is included.

Host build for the tests:

```sh
cmake -S native -B build -DCMAKE_BUILD_TYPE=Release && cmake --build build
```
