import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crisperplayer/services/db/app_database.dart';
import 'package:crisperplayer/services/podcast/podcast_extras.dart';
import 'package:crisperplayer/services/transcription/passage_search_service.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';

import 'support/fake_embed.dart';
import 'support/playback_harness.dart';

TranscriptCue cue(int from, int to, String text) =>
    TranscriptCue(Duration(seconds: from), Duration(seconds: to), text);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late PlaybackHarness h;
  late Directory store, scratch;
  late File program, model;

  Future<void> transcript(String id, List<TranscriptCue> cues) async {
    if (await h.db.getBook(id) == null) await h.book(id, [600]);
    await h.db
        .into(h.db.transcripts)
        .insertOnConflictUpdate(
          TranscriptsCompanion.insert(
            bookId: id,
            sourceUrl: const Value('crispasr:tiny'),
            cuesJson: jsonEncode([for (final c in cues) c.toJson()]),
          ),
        );
  }

  PassageSearchService service(FakeEmbed embed, {String? modelPath}) =>
      PassageSearchService(
        db: h.db,
        setup: () => EmbedderSetup(
          executable: program.path,
          model: modelPath ?? model.path,
        ),
        storeDir: () async => store,
        start: embed.start,
        scratch: () async => scratch.createTemp('job'),
      );

  setUp(() async {
    h = PlaybackHarness();
    await h.init();
    store = await h.root.createTemp('store');
    scratch = await h.root.createTemp('scratch');
    program = await File('${store.path}/crispembed').writeAsString('');
    model = await File('${store.path}/minilm.gguf').writeAsString('');
  });
  tearDown(() => h.dispose());

  test('passages join cues up to the window and break at long gaps', () {
    final passages = buildPassages(
      [
        cue(0, 10, 'One.'),
        cue(10, 20, ' Two\nlines. '),
        cue(20, 31, 'Three.'),
        cue(31, 35, 'Four.'),
        cue(60, 62, 'After a pause.'),
        cue(62, 63, '   '),
      ],
      window: const Duration(seconds: 30),
      maxGap: const Duration(seconds: 10),
    );
    expect(
      [for (final p in passages) (p.start.inSeconds, p.end.inSeconds, p.text)],
      [
        (0, 31, 'One. Two lines. Three.'),
        (31, 35, 'Four.'),
        (60, 62, 'After a pause.'),
      ],
    );
  });

  test('cosine and CrispEmbed JSON parsing', () {
    expect(
      cosine(Float32List.fromList([1, 0]), Float32List.fromList([2, 0])),
      closeTo(1, 1e-6),
    );
    expect(
      cosine(Float32List.fromList([1, 0]), Float32List.fromList([0, 1])),
      0,
    );
    expect(cosine(Float32List(2), Float32List(3)), 0);
    final vectors = parseCrispEmbedJson(
      '[{"text": "a", "embedding": [0.5, -1]}]',
    );
    expect(vectors.single, [0.5, -1]);
    expect(() => parseCrispEmbedJson('{}'), throwsFormatException);
  });

  test('indexes a transcript and finds a passage by meaning', () async {
    await transcript('sea', [
      cue(0, 20, 'We baked a loaf in the old oven.'),
      cue(100, 120, 'The vessel left the harbour at dawn.'),
      cue(200, 220, 'She wrote him a letter every week.'),
    ]);
    final embed = FakeEmbed();
    final search = service(embed);
    expect(await search.state('sea'), PassageIndexState.none);
    expect(await search.index('sea'), 3);
    expect(embed.calls.single, containsAllInOrder(['-m', model.path]));
    expect(embed.calls.single, contains('--json'));
    expect(await search.state('sea'), PassageIndexState.current);
    expect(scratch.listSync(), isEmpty, reason: 'temporary input removed');

    final hits = await search.search('boats', bookId: 'sea', limit: 2);
    expect(hits.first.passage.start, const Duration(seconds: 100));
    expect(hits.first.bookId, 'sea');
    expect(hits.first.score, greaterThan(hits.last.score));
    expect(hits, hasLength(2));

    // A fresh service reads the index from disk.
    final reloaded = service(FakeEmbed());
    final again = await reloaded.search('post', bookId: 'sea');
    expect(again.first.passage.text, contains('letter'));
  });

  test(
    'an E5 model is told what is a passage and what is a question',
    () async {
      await transcript('sea', [cue(0, 20, 'The vessel left the harbour.')]);
      final e5 = await File(
        '${store.path}/multilingual-e5.gguf',
      ).writeAsString('');
      final embed = FakeEmbed();
      final search = service(embed, modelPath: e5.path);
      await search.index('sea');
      expect(embed.calls.last, containsAllInOrder(['--prefix', 'passage: ']));
      await search.search('boats', bookId: 'sea');
      expect(embed.calls.last, containsAllInOrder(['--prefix', 'query: ']));

      // An index by an earlier version, which made no difference.
      final file = store
          .listSync(recursive: true)
          .whereType<File>()
          .firstWhere((f) => f.path.endsWith('.json'));
      final old = jsonDecode(await file.readAsString()) as Map<String, dynamic>;
      old['model'] = 'multilingual-e5.gguf';
      await file.writeAsString(jsonEncode(old));
      final later = service(FakeEmbed(), modelPath: e5.path);
      expect(await later.state('sea'), PassageIndexState.stale);
    },
  );

  test('each model family gets its own words', () {
    ({String query, String passage})? of(String name) =>
        EmbedderSetup(executable: '', model: '/models/$name').prefixes;
    expect(of('all-MiniLM-L6-v2-q8_0.gguf'), isNull);
    expect(of('bge-m3-q8_0.gguf'), isNull);
    expect(of('bge-small-en-v1.5.gguf')!.passage, '');
    expect(of('bge-small-en-v1.5.gguf')!.query, startsWith('Represent'));
    expect(of('snowflake-arctic-embed-m.gguf')!.query, startsWith('Represent'));
    expect(of('snowflake-arctic-embed-l-v2.gguf')!.query, 'query: ');
    expect(of('nomic-embed-text-v1.5.gguf')!.passage, 'search_document: ');
    expect(of('nomic-v2-moe-q8_0.gguf')!.query, 'search_query: ');
    expect(of('F2LLM-v2-0.6B.gguf')!.query, endsWith('\nQuery: '));
    expect(of('lfm2.5-embedding-350m.gguf')!.passage, 'document: ');
    // Only the file counts, not the folder it lies in.
    expect(
      const EmbedderSetup(executable: '', model: '/e5/minilm.gguf').prefixes,
      isNull,
    );
  });

  test('searches every indexed book and skips other models', () async {
    await transcript('a', [cue(0, 10, 'Bread from the oven.')]);
    await transcript('b', [cue(0, 10, 'A gale tore the sail.')]);
    final search = service(FakeEmbed());
    await search.index('a');
    await search.index('b');
    expect(await search.indexedBooks(), ['a', 'b']);
    final hits = await search.search('tempest');
    expect(hits.first.bookId, 'b');
    expect(hits, hasLength(2));

    final other = await File('${store.path}/e5.gguf').writeAsString('');
    final otherModel = service(FakeEmbed(), modelPath: other.path);
    expect(await otherModel.state('a'), PassageIndexState.stale);
    await expectLater(
      otherModel.search('tempest'),
      throwsA(
        isA<StateError>().having((e) => e.message, 'message', contains('e5')),
      ),
    );
  });

  test(
    'a changed transcript makes the index stale; delete removes it',
    () async {
      await transcript('c', [cue(0, 10, 'The ship.')]);
      final search = service(FakeEmbed());
      await search.index('c');
      await transcript('c', [cue(0, 10, 'The ship sailed.')]);
      expect(await search.state('c'), PassageIndexState.stale);
      expect(await search.delete('c'), isTrue);
      expect(await search.state('c'), PassageIndexState.none);
      expect(await search.indexedBooks(), isEmpty);
      expect(await search.delete('c'), isFalse);
    },
  );

  test('refuses without a transcript, setup or working model', () async {
    final search = service(FakeEmbed());
    await expectLater(search.index('none'), throwsStateError);
    expect(search.indexing, isNull);

    await transcript('d', [cue(0, 10, 'Words.')]);
    final broken = service(FakeEmbed(exitCode: 1));
    await expectLater(
      broken.index('d'),
      throwsA(
        isA<StateError>().having(
          (e) => e.message,
          'message',
          contains('not an embedding model'),
        ),
      ),
    );
    expect(await broken.state('d'), PassageIndexState.none);

    final unset = PassageSearchService(
      db: h.db,
      setup: () => const EmbedderSetup(executable: '', model: ''),
      storeDir: () async => store,
    );
    await expectLater(unset.index('d'), throwsStateError);
    await expectLater(unset.search('x'), throwsStateError);
  });

  test('cancelling indexing stops the process and stores nothing', () async {
    await transcript('e', [cue(0, 10, 'Words.')]);
    final embed = FakeEmbed(hang: true);
    final search = service(embed);
    final job = search.index('e');
    expect(search.indexing, 'e');
    await embed.started.future;
    search.cancel();
    await expectLater(job, throwsStateError);
    expect(search.indexing, isNull);
    expect(await search.state('e'), PassageIndexState.none);
  });
}
