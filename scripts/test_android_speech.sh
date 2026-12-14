#!/bin/bash
# Transcribe real speech with the Android build on the connected x86-64
# emulator: scripts/test_android_speech.sh BUILD_DIR MODEL
set -euo pipefail
build=$1 model=$2
here=/data/local/tmp/speech
fixtures=packages/crisper_speech/test/fixtures
adb shell "rm -rf $here && mkdir -p $here"
adb push "$build/libcrisper_speech.so" "$build/transcribe" \
  "$build/libc++_shared.so" "$model" $fixtures/jfk.wav $fixtures/jfk.m4a $here/
for audio in jfk.wav jfk.m4a; do
  result=$(adb shell "cd $here && chmod 755 transcribe && \
    LD_LIBRARY_PATH=. timeout 300 ./transcribe $(basename "$model") $audio")
  echo "$audio: $result"
  grep -qi 'what you can do for your country' <<<"$result"
  grep -q '"language":"en"' <<<"$result"
  # The whole recording was decoded.
  grep -qE '^1(09|10)[0-9]{2} ms' <<<"$result"
done
