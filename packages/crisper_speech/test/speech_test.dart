import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:crisper_speech/crisper_speech.dart';
import 'package:flutter_test/flutter_test.dart';

/// Needs a host build of ../native; the last group also needs a model and a
/// recording of the sentence "ask not what your country can do for you".
final _library = Platform.environment['CRISPER_SPEECH_LIBRARY_PATH'];
final _model = Platform.environment['CRISPER_SPEECH_MODEL'];
final _embedder = Platform.environment['CRISPER_EMBED_MODEL'];
final _speech = Platform.environment['CRISPER_SPEECH_AUDIO'];

Uint8List wav(Int16List samples, {int rate = 16000, int channels = 1}) {
  final head = ByteData(44);
  void tag(int at, String text) =>
      head.buffer.asUint8List().setAll(at, ascii.encode(text));
  tag(0, 'RIFF');
  head.setUint32(4, 36 + samples.lengthInBytes, Endian.little);
  tag(8, 'WAVEfmt ');
  head
    ..setUint32(16, 16, Endian.little)
    ..setUint16(20, 1, Endian.little)
    ..setUint16(22, channels, Endian.little)
    ..setUint32(24, rate, Endian.little)
    ..setUint32(28, rate * channels * 2, Endian.little)
    ..setUint16(32, channels * 2, Endian.little)
    ..setUint16(34, 16, Endian.little);
  tag(36, 'data');
  head.setUint32(40, samples.lengthInBytes, Endian.little);
  return (BytesBuilder()
        ..add(head.buffer.asUint8List())
        ..add(samples.buffer.asUint8List()))
      .takeBytes();
}

void main() {
  test('without native code it says so', () async {
    expect(CrisperSpeech.available, isFalse);
    expect(
      () => CrisperSpeech.start(model: 'm', audio: 'a'),
      throwsUnsupportedError,
    );
    expect(await CrisperSpeech.prepare(libraryPath: '/missing.so'), isFalse);
  });

  group('native', () {
    late Directory directory;
    setUpAll(() async {
      directory = await Directory.systemTemp.createTemp('speech_test_');
      expect(await CrisperSpeech.prepare(libraryPath: _library), isTrue);
    });
    tearDownAll(() => directory.delete(recursive: true));

    Future<String> file(String name, List<int> bytes) async =>
        (await File('${directory.path}/$name').writeAsBytes(bytes)).path;

    Matcher says(String text) =>
        throwsA(isA<SpeechException>().having((e) => e.message, 'why', text));

    test('missing audio and damaged models are reported', () async {
      final audio = await file('a "quoted" ü.wav', wav(Int16List(16000)));
      final model = await file('bad.bin', Uint8List(100));
      await expectLater(
        CrisperSpeech.start(model: model, audio: '/missing.wav').result,
        throwsA(isA<SpeechException>()),
      );
      await expectLater(
        CrisperSpeech.start(model: model, audio: audio).result,
        says('The model cannot be read'),
      );
    });

    test(
      'texts of similar meaning lie close together',
      () async {
        final run = CrisperSpeech.embed(
          model: _embedder!,
          texts: [
            'How do I bake bread?',
            'Knead the dough, let it rise, then put it in the oven.',
            'The ship left the harbour at dawn.',
          ],
        );
        final [query, bread, ship] = await run.result;
        double dot(Float32List a, Float32List b) {
          var sum = 0.0;
          for (var i = 0; i < a.length; i++) {
            sum += a[i] * b[i];
          }
          return sum;
        }

        expect(dot(query, query), closeTo(1, 1e-4));
        expect(dot(query, bread), greaterThan(dot(query, ship) + 0.1));
        expect(run.done, 3);

        final many = CrisperSpeech.embed(
          model: _embedder!,
          texts: List.filled(20000, 'The ship left the harbour at dawn.'),
        );
        Future<void>.delayed(const Duration(milliseconds: 300), many.cancel);
        await expectLater(
          many.result,
          throwsA(isA<SpeechException>().having((e) => e.cancelled, 'c', true)),
        );
      },
      skip: _embedder == null ? 'no embedding model' : null,
    );

    test('a file that is no embedding model is refused', () async {
      final bad = await file('bad.gguf', Uint8List(100));
      await expectLater(
        CrisperSpeech.embed(model: bad, texts: ['a']).result,
        says('The model cannot be read'),
      );
    });

    group('with a model', () {
      String words(String json) => [
        for (final s in (jsonDecode(json) as Map)['transcription'] as List)
          (s as Map)['text'],
      ].join(' ').toLowerCase();

      test('speech becomes text', () async {
        final run = CrisperSpeech.start(model: _model!, audio: _speech!);
        final json = await run.result;
        expect((jsonDecode(json) as Map)['result'], {'language': 'en'});
        expect(words(json), contains('your country can do for you'));
        expect(run.progress.inSeconds, 11);
        run.cancel(); // after the end: no effect
      });

      test('other rates and stereo are converted', () async {
        // The 16 kHz recording, stretched to 44.1 kHz stereo.
        final data = await File(_speech!).readAsBytes();
        final source = data.buffer.asInt16List(44);
        final count = source.length * 441 ~/ 160;
        final out = Int16List(count * 2);
        for (var i = 0; i < count; i++) {
          final at = i * 160 / 441, j = at.floor();
          final next = source[min(j + 1, source.length - 1)];
          final value = source[j] + (next - source[j]) * (at - j);
          out[2 * i] = (value * 1.5).round().clamp(-32768, 32767);
          out[2 * i + 1] = (value / 2).round();
        }
        final audio = await file(
          'stereo.wav',
          wav(out, rate: 44100, channels: 2),
        );
        final run = CrisperSpeech.start(
          model: _model!,
          audio: audio,
          language: 'en',
        );
        expect(words(await run.result), contains('your country can do'));
        expect(run.progress.inMilliseconds, closeTo(11000, 5));
      });

      test('cancelling stops it', () async {
        final audio = await file('long.wav', wav(Int16List(16000 * 600)));
        final run = CrisperSpeech.start(model: _model!, audio: audio);
        final watch = Stopwatch()..start();
        Future<void>.delayed(const Duration(milliseconds: 300), run.cancel);
        await expectLater(
          run.result,
          throwsA(
            isA<SpeechException>().having((e) => e.cancelled, 'flag', true),
          ),
        );
        expect(watch.elapsed, lessThan(const Duration(seconds: 20)));
      });

      test('an unknown language is refused', () async {
        await expectLater(
          CrisperSpeech.start(
            model: _model!,
            audio: _speech!,
            language: 'xx',
          ).result,
          says('The model does not know this language'),
        );
      });
    }, skip: _model == null || _speech == null ? 'no model' : null);
  }, skip: _library == null ? 'no native library' : null);
}
