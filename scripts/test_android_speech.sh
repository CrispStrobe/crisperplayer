#!/bin/bash
# Transcribe real speech and compare texts with the Android build on the connected x86-64
# emulator: scripts/test_android_speech.sh BUILD_DIR MODEL EMBEDDING_MODEL
set -euo pipefail
build=$1 model=$2 embedder=$3
here=/data/local/tmp/speech
fixtures=packages/crisper_speech/test/fixtures
adb shell "rm -rf $here && mkdir -p $here"
adb push "$build/libcrisper_speech.so" "$build/transcribe" \
  "$build/libc++_shared.so" "$model" "$embedder" $fixtures/jfk.wav $fixtures/jfk.m4a $here/
for audio in jfk.wav jfk.m4a; do
  result=$(adb shell "cd $here && chmod 755 transcribe && \
    LD_LIBRARY_PATH=. timeout 300 ./transcribe $(basename "$model") $audio")
  echo "$audio: $result"
  grep -qi 'what you can do for your country' <<<"$result"
  grep -q '"language":"en"' <<<"$result"
  # The whole recording was decoded.
  grep -qE '^1(09|10)[0-9]{2} ms' <<<"$result"
done

# The passage that answers the question must be the closest one.
result=$(adb shell "cd $here && LD_LIBRARY_PATH=. timeout 120 ./transcribe \
  --embed $(basename "$embedder") 'How do I bake bread?' \
  'The ship left the harbour at dawn.' \
  'Knead the dough, let it rise, then put it in the oven.' \
  'Her letters were in a box in the attic.'")
echo "$result"
[ "$(grep -c '^0\.' <<<"$result")" = 3 ]
sort -rn <<<"$result" | head -1 | grep -q dough
