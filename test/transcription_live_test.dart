// Opt-in: the real CrispASR on two spoken passages. Skipped unless both
// are set (macOS only; the passages are spoken with `say`):
//
//   CRISPER_ASR_BIN    path to the crispasr program
//   CRISPER_ASR_MODEL  path to a Whisper-family model, e.g. ggml-tiny.bin
@Tags(['live'])
library;

import 'dart:convert';
import 'dart:io';

import 'package:crisperplayer/services/db/app_database.dart';
import 'package:crisperplayer/services/podcast/podcast_extras.dart';
import 'package:crisperplayer/services/transcription/transcription_service.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';

import 'support/playback_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final bin = Platform.environment['CRISPER_ASR_BIN'] ?? '';
  final model = Platform.environment['CRISPER_ASR_MODEL'] ?? '';
  final skip = bin.isEmpty || model.isEmpty || !Platform.isMacOS
      ? 'set CRISPER_ASR_BIN and CRISPER_ASR_MODEL on macOS'
      : null;

  test(
    'two spoken passages become searchable text in book time',
    () async {
      final h = PlaybackHarness();
      await h.init();
      try {
        final dir = await h.root.createTemp('speech');
        Future<(String, int)> speak(
          String name,
          String text,
          String format,
        ) async {
          final aiff = '${dir.path}/$name.aiff';
          final out = '${dir.path}/$name.$format';
          expect((await Process.run('say', ['-o', aiff, text])).exitCode, 0);
          final args = format == 'wav'
              ? ['-f', 'WAVE', '-d', 'LEI16@16000']
              : ['-f', 'm4af', '-d', 'aac'];
          expect(
            (await Process.run('afconvert', [...args, aiff, out])).exitCode,
            0,
          );
          final info = (await Process.run('afinfo', [out])).stdout as String;
          final seconds = double.parse(
            RegExp(r'estimated duration: ([\d.]+)').firstMatch(info)!.group(1)!,
          );
          return (out, (seconds * 1000).round());
        }

        final one = await speak(
          'one',
          'The lighthouse keeper counted seven ships before dawn.',
          'wav',
        );
        final two = await speak(
          'two',
          'Maria planted tomatoes in the garden behind the old library.',
          'm4a',
        );
        await h.db.upsertBook(
          BooksCompanion.insert(
            id: 'spoken',
            title: 'Spoken',
            filePathsJson: AppDatabase.encodePaths([one.$1, two.$1]),
            addedAtMs: 0,
          ),
        );
        await h.db.replaceTracks('spoken', [
          for (final (i, t) in [one, two].indexed)
            BookTracksCompanion.insert(
              bookId: 'spoken',
              trackIndex: i,
              filePath: t.$1,
              durationMs: Value(t.$2),
            ),
        ]);
        final service = TranscriptionService(
          db: h.db,
          setup: () =>
              TranscriberSetup(executable: bin, model: model, language: 'en'),
        );
        expect(await service.transcribe('spoken'), greaterThanOrEqualTo(2));
        final row = await h.db.select(h.db.transcripts).getSingle();
        final cues = [
          for (final c in jsonDecode(row.cuesJson) as List)
            ?TranscriptCue.fromJson(c),
        ];
        TranscriptCue find(String word) =>
            cues.firstWhere((c) => c.text.toLowerCase().contains(word));
        final lighthouse = find('ships');
        final tomatoes = find('tomatoes');
        expect(lighthouse.start.inMilliseconds, lessThan(one.$2));
        // The second passage is placed after the first file, in book time.
        expect(tomatoes.start.inMilliseconds, greaterThanOrEqualTo(one.$2));
        expect(
          tomatoes.end.inMilliseconds,
          lessThanOrEqualTo(one.$2 + two.$2 + 500),
        );
      } finally {
        await h.dispose();
      }
    },
    skip: skip,
    timeout: const Timeout(Duration(minutes: 3)),
  );
}
