// HE-AAC recordings through the decoder of the operating system.
import 'dart:ffi';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:crisper_audio/src/decoder.dart';
import 'package:ffi/ffi.dart';
import 'package:flutter_test/flutter_test.dart';

String fixture(String name) {
  final local = File('test/fixtures/$name');
  return local.existsSync()
      ? local.path
      : 'packages/crisper_audio/test/fixtures/$name';
}

/// By how many frames the left channel of [pcm] lags behind the signal in
/// `fixtures/README.md`, between -1500 and 1500.
int _lag(Float32List pcm) {
  double source(int frame) {
    final t = frame / 44100;
    const turn = 2 * math.pi;
    return (0.55 + 0.35 * math.sin(turn * 1.7 * t)) *
        (0.20 * math.sin(turn * (300 * t + 300 * t * t)) +
            0.15 * math.sin(turn * 740 * t));
  }

  final wanted = Float64List.fromList([
    for (var i = 44100 - 1500; i < 44100 + 6000 + 1500; i++) source(i),
  ]);
  var best = 0.0, at = 0;
  for (var lag = -1500; lag <= 1500; lag++) {
    var sum = 0.0;
    for (var i = 0; i < 6000; i++) {
      sum += pcm[(44100 + i) * 2] * wanted[i + 1500 - lag];
    }
    if (sum > best) (best, at) = (sum, lag);
  }
  return at;
}

void main() {
  final libraryPath = Platform.environment['CRISPER_AUDIO_LIBRARY_PATH'];
  final skip = libraryPath == null
      ? 'Set CRISPER_AUDIO_LIBRARY_PATH to run real decoder regressions'
      : null;

  Float32List all(PcmDecoder decoder, Pointer<Float> buffer) {
    final out = Float32List(decoder.totalFrames * decoder.channels);
    for (var at = 0; ;) {
      final n = decoder.readFrames(buffer, 3001) * decoder.channels;
      if (n == 0) {
        expect(at, out.length);
        return out;
      }
      out.setRange(at, at + n, buffer.asTypedList(n));
      at += n;
    }
  }

  for (final (name, format, seconds) in [
    ('stereo_he.m4b', 'aac-plus-mp4', 4.0),
    ('stereo_he_v2.m4b', 'aac-plus-mp4', 4.0),
    // HE-AAC whose configuration only mentions its AAC-LC core.
    ('stereo_he_unsignalled.m4b', 'aac-plus-mp4', 4.13),
    ('stereo_he.aac', 'aac-plus-adts', 4.13),
    ('stereo_he_v2.aac', 'aac-plus-adts', 4.13),
  ]) {
    test('$name plays in full and seeks exactly', () {
      final buffer = calloc<Float>(4096 * 2);
      final decoder = PcmDecoder.open(
        fixture(name),
        library: DynamicLibrary.open(libraryPath!),
      );
      try {
        expect(decoder.format, format);
        expect(decoder.sampleRate, 44100);
        expect(decoder.channels, 2);
        expect(decoder.totalFrames / 44100, closeTo(seconds, 0.02));
        final whole = all(decoder, buffer);
        if (seconds == 4.0) {
          // Trimmed by their iTunSMPB tag, they start with the recording.
          expect(_lag(whole), 0);
        }
        for (final at in [0, 1, 2047, 2048, 40000, 73113, 150001]) {
          decoder.seek(at);
          expect(decoder.positionFrames, at);
          final n = decoder.readFrames(buffer, 1024) * 2;
          final pcm = buffer.asTypedList(n);
          double difference(int shift) {
            var error = 0.0, energy = 0.0;
            for (var i = 0; i < n; i++) {
              final j = at * 2 + i + shift * 2;
              if (j < 0) continue;
              error += math.pow(pcm[i] - whole[j], 2);
              energy += whole[j] * whole[j];
            }
            return error / math.max(energy, 1e-9);
          }

          printOnFailure(
            '$at: ${[for (var s = -2; s < 3; s++) difference(s)]}',
          );
          expect(difference(0), lessThan(0.02), reason: 'seek to $at');
          expect(difference(0), lessThan(difference(3)));
        }
        decoder.seek(decoder.totalFrames);
        expect(decoder.readFrames(buffer, 10), 0);
      } finally {
        decoder.dispose();
        calloc.free(buffer);
      }
    }, skip: skip);
  }
}
