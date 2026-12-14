// Opt-in: the real CrispEmbed on a small transcript. Skipped unless both
// are set (desktop only):
//
//   CRISPER_EMBED_BIN    path to the crispembed program
//   CRISPER_EMBED_MODEL  path to a text-embedding GGUF, e.g.
//                        all-MiniLM-L6-v2-iq4_xs.gguf
//
// With CRISPER_SPEECH_LIBRARY_PATH instead of CRISPER_EMBED_BIN, the embedder
// of the phone apps runs (packages/crisper_speech).
@Tags(['live'])
library;

import 'dart:convert';
import 'dart:io';

import 'package:crisper_speech/crisper_speech.dart';
import 'package:crisperplayer/services/db/app_database.dart';
import 'package:crisperplayer/services/podcast/podcast_extras.dart';
import 'package:crisperplayer/services/transcription/passage_search_service.dart';
import 'package:crisperplayer/services/transcription/speech_models.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';

import 'support/playback_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final bin = Platform.environment['CRISPER_EMBED_BIN'] ?? '';
  final model = Platform.environment['CRISPER_EMBED_MODEL'] ?? '';
  final library = Platform.environment['CRISPER_SPEECH_LIBRARY_PATH'] ?? '';
  final builtIn = bin.isEmpty && library.isNotEmpty;
  final skip = (bin.isEmpty && !builtIn) || model.isEmpty
      ? 'set CRISPER_EMBED_BIN and CRISPER_EMBED_MODEL'
      : null;

  test(
    'a question finds the passage that answers it, in other words',
    () async {
      final h = PlaybackHarness();
      await h.init();
      try {
        await h.book('book', [3600]);
        const lines = [
          'The lighthouse keeper climbed the stairs and lit the lamp.',
          'In the village, the baker pulled warm loaves from the oven.',
          'A storm rolled in and the fishing boats raced for the harbour.',
          'Years later she found his letters in a box in the attic.',
          'The children learned their sums from a strict old teacher.',
        ];
        await h.db
            .into(h.db.transcripts)
            .insert(
              TranscriptsCompanion.insert(
                bookId: 'book',
                sourceUrl: const Value('crispasr:test'),
                cuesJson: jsonEncode([
                  for (var i = 0; i < lines.length; i++)
                    TranscriptCue(
                      Duration(minutes: i * 5),
                      Duration(minutes: i * 5, seconds: 20),
                      lines[i],
                    ).toJson(),
                ]),
              ),
            );
        final store = await h.root.createTemp('store');
        if (builtIn) await CrisperSpeech.prepare(libraryPath: library);
        final search = PassageSearchService(
          db: h.db,
          models: builtIn
              ? SpeechModels(directory: () async => File(model).parent)
              : null,
          setup: () => EmbedderSetup(executable: bin, model: model),
          storeDir: () async => store,
        );
        expect(await search.index('book'), lines.length);

        // A fixed set of known queries, worded unlike their passages.
        final known = {
          'ships caught in bad weather': 10,
          'fresh bread': 5,
          'old correspondence': 15,
          'school lessons': 20,
          'who keeps the light burning at night': 0,
          'arithmetic in the classroom': 20,
          'sailors hurrying back to port': 10,
          'something discovered upstairs among old things': 15,
          // Other languages need a multilingual model.
          if (model.contains('multilingual')) ...{
            'frisches Brot': 5,
            'un orage en mer': 10,
            'Wer sorgt dafür, dass das Licht brennt?': 0,
          },
        };
        var top1 = 0, top3 = 0;
        for (final MapEntry(key: query, value: minute) in known.entries) {
          final hits = await search.search(query, bookId: 'book', limit: 3);
          final minutes = [for (final h in hits) h.passage.start.inMinutes];
          if (minutes.first == minute) top1++;
          if (minutes.contains(minute)) top3++;
        }
        // ignore: avoid_print
        print(
          'passage search: top-1 $top1/${known.length}, '
          'top-3 $top3/${known.length}',
        );
        expect(top3, known.length, reason: 'every answer in the top three');
        expect(top1, greaterThanOrEqualTo(known.length - 1));
      } finally {
        await h.dispose();
      }
    },
    skip: skip,
    timeout: const Timeout(Duration(minutes: 3)),
  );
}
