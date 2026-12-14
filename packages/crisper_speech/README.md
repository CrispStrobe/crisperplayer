# crisper_speech

Two blocking C functions (`native/crisper_speech.h`), called from a Dart
isolate, that work on the phone itself:

- `crisper_speech_transcribe`: an audio file into text, with the Whisper core of
  [CrispASR](https://github.com/CrispStrobe/CrispASR) 0.8.59;
- `crisper_embed`: texts into vectors, for search by meaning, with BERT and
  XLM-RoBERTa models in GGUF files. The encoder is in `native/crisper_embed.cpp`;
  the tokenizers are [CrispEmbed](https://github.com/CrispStrobe/CrispEmbed)'s.

- **Sources:** `native/vendor/crispasr` is an unmodified subset of CrispASR
  commit `c7c452ce549859b03a99a17f300c39f36d64f638` and its `ggml` submodule
  (`b2c04a757044b418009c9ec7b36485429f0b714e`), both MIT. It holds the files the
  Whisper model needs on a CPU, and nothing else. `native/generated` replaces the
  one header that ggml's own build would generate.
  `native/vendor/crispembed` holds CrispEmbed's tokenizers, also unmodified.
  The two `UPSTREAM*.json` files list every file's hash.
- **Audio** is decoded by the system (AudioToolbox, Android NDK media) and
  converted to 16 kHz mono here. Other hosts read 16-bit WAV, for tests.
- **Memory:** a long file is transcribed in parts of five minutes. A sentence
  cut off at the end of a part is heard again in the next one.
- **Size:** about 1.5 MB per processor type. No model is included.

Host build for the tests:

```sh
cmake -S native -B build -DCMAKE_BUILD_TYPE=Release && cmake --build build
```
