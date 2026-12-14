import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crisper_speech/crisper_speech.dart';
import 'package:crisperplayer/services/db/app_database.dart';
import 'package:crisperplayer/services/transcription/passage_search_service.dart';
import 'package:crisperplayer/services/transcription/speech_models.dart';
import 'package:crisperplayer/services/transcription/transcription_service.dart';
import 'package:crisperplayer/widgets/phone_model_setup.dart';
import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'support/playback_harness.dart';

class FakeRun implements SpeechRun {
  FakeRun(this.model, this.audio, this.language);
  final String model, audio, language;
  final done = Completer<String>();
  @override
  Duration progress = Duration.zero;
  @override
  Future<String> get result => done.future;
  @override
  void cancel() =>
      done.completeError(const SpeechException('Cancelled', cancelled: true));
  void finish(String text) => done.complete(
    jsonEncode({
      'result': {'language': 'de'},
      'transcription': [
        {
          'offsets': {'from': 1000, 'to': 2000},
          'text': text,
        },
      ],
    }),
  );
}

class FakeEmbedRun implements EmbedRun {
  FakeEmbedRun(this.answer);
  final Completer<List<Float32List>> answer;
  @override
  int get done => 1;
  @override
  Future<List<Float32List>> get result => answer.future;
  @override
  void cancel() =>
      answer.completeError(const SpeechException('Cancelled', cancelled: true));
}

void main() {
  late PlaybackHarness h;
  late Directory folder;
  final weights = List.generate(5000, (i) => i % 251);
  final model = SpeechModel(
    'ggml-test.bin',
    'Test',
    '',
    weights.length,
    '${sha256.convert(weights)}',
  );

  setUp(() async {
    h = PlaybackHarness();
    await h.init();
    folder = Directory('${h.root.path}/speech-models');
  });
  tearDown(() => h.dispose());

  SpeechModels models([http.Client Function()? client]) =>
      SpeechModels(directory: () async => folder, client: client);

  test('a model is downloaded, checked and deleted', () async {
    final asked = <Uri>[];
    final store = models(
      () => MockClient((r) async {
        asked.add(r.url);
        return http.Response.bytes(weights, 200);
      }),
    );
    expect(await store.installed(), isEmpty);
    expect(await store.download(model), isTrue);
    expect(asked.single.host, 'huggingface.co');
    expect(await store.installed(), ['ggml-test.bin']);
    expect(await (await store.file('ggml-test.bin')).readAsBytes(), weights);
    expect(store.downloading, isNull);
    await store.delete('ggml-test.bin');
    expect(await store.installed(), isEmpty);
  });

  test('a changed, short or refused download leaves nothing', () async {
    for (final answer in [
      http.Response.bytes([...weights]..[9] = 0, 200),
      http.Response.bytes(weights.sublist(0, 4000), 200),
      http.Response.bytes([...weights, 1], 200),
      http.Response('gone', 404),
    ]) {
      final store = models(() => MockClient((_) async => answer));
      await expectLater(store.download(model), throwsA(anything));
      expect(folder.listSync(), isEmpty);
      expect(store.downloading, isNull);
    }
  });

  test('a cancelled download leaves nothing', () async {
    final body = StreamController<List<int>>();
    final store = models(
      () => MockClient.streaming(
        (_, _) async => http.StreamedResponse(body.stream, 200),
      ),
    );
    final result = store.download(model);
    body.add(weights.sublist(0, 2500));
    while (store.progress < 0.5) {
      await Future<void>.delayed(const Duration(milliseconds: 1));
    }
    store.cancel();
    body.add(weights.sublist(2500));
    expect(await result, isFalse);
    expect(folder.listSync(), isEmpty);
    await body.close();
  });

  test('only model files are taken over', () async {
    final store = models();
    final text = await File('${h.root.path}/notes.bin').writeAsString('hello');
    await expectLater(store.add(text.path), throwsStateError);
    final own = await File(
      '${h.root.path}/ggml-own.bin',
    ).writeAsBytes([...'lmgg'.codeUnits, 1, 2]);
    expect(await store.add(own.path), 'ggml-own.bin');
    expect(await store.installed(), ['ggml-own.bin']);
  });

  group('transcribing', () {
    final runs = <FakeRun>[];
    late TranscriptionService service;

    setUp(() async {
      runs.clear();
      await folder.create();
      await File('${folder.path}/ggml-test.bin').writeAsBytes(weights);
      final paths = [for (var i = 0; i < 2; i++) '${h.root.path}/$i.m4b'];
      for (final path in paths) {
        await File(path).writeAsBytes([0]);
      }
      await h.db.upsertBook(
        BooksCompanion.insert(
          id: 'b',
          title: 'b',
          filePathsJson: AppDatabase.encodePaths(paths),
          addedAtMs: 0,
        ),
      );
      await h.db.replaceTracks('b', [
        for (final (i, path) in paths.indexed)
          BookTracksCompanion.insert(
            bookId: 'b',
            trackIndex: i,
            filePath: path,
            durationMs: const Value(60000),
          ),
      ]);
      service = TranscriptionService(
        db: h.db,
        // An old absolute path: iOS moved the folder since.
        setup: () => const TranscriberSetup(
          executable: '',
          model: '/old/container/ggml-test.bin',
        ),
        models: models(),
        speech: ({required model, required audio, language = 'auto'}) {
          final run = FakeRun(model, audio, language);
          runs.add(run);
          return run;
        },
      );
    });
    tearDown(() => service.dispose());

    Future<void> until(bool Function() done) async {
      while (!done()) {
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }
    }

    test('tracks run one by one and land in book time', () async {
      final result = service.transcribe('b');
      await until(() => runs.length == 1);
      expect(runs.single.model, '${folder.path}/ggml-test.bin');
      expect(runs.single.language, 'auto');
      runs.single.progress = const Duration(seconds: 30);
      await until(() => (service.job?.progress ?? 0) > 0);
      expect(service.job!.progress, 0.25);
      runs.single.finish('Eins');
      await until(() => runs.length == 2);
      expect(runs.last.language, 'de', reason: 'detected in the first track');
      runs.last.finish('Zwei');
      expect(await result, 2);
      final row = await h.db.select(h.db.transcripts).getSingle();
      expect(row.sourceUrl, 'crispasr:ggml-test.bin');
      expect(row.language, 'de');
      expect(row.cuesJson, contains('61000'));
      expect(service.isRunning, isFalse);
    });

    test('cancelling and failing store nothing', () async {
      var result = service.transcribe('b');
      await until(() => runs.length == 1);
      service.cancel();
      await expectLater(result, throwsA(isA<TranscriptionCancelled>()));
      result = service.transcribe('b');
      await until(() => runs.length == 2);
      runs.last.done.completeError(const SpeechException('The audio is bad'));
      await expectLater(
        result,
        throwsA(
          isA<StateError>().having((e) => e.message, 'why', 'The audio is bad'),
        ),
      );
      expect(await h.db.select(h.db.transcripts).get(), isEmpty);
      expect(service.isRunning, isFalse);
    });
  });

  group('searching by meaning', () {
    final asked = <List<String>>[];
    late List<Completer<List<Float32List>>> answers;

    Future<PassageSearchService> service(String name) async {
      asked.clear();
      answers = [];
      await folder.create();
      await File('${folder.path}/$name').writeAsBytes(weights);
      await h.book('b', [600]);
      await h.db
          .into(h.db.transcripts)
          .insert(
            TranscriptsCompanion.insert(
              bookId: 'b',
              cuesJson: jsonEncode([
                for (final (i, text) in ['Ships', 'Bread'].indexed)
                  [i * 60000, i * 60000 + 20000, '', text],
              ]),
            ),
          );
      final search = PassageSearchService(
        db: h.db,
        setup: () => EmbedderSetup(executable: '', model: name),
        storeDir: () async => h.root,
        models: models(),
        embedder: ({required model, required texts}) {
          expect(model, '${folder.path}/$name');
          asked.add(texts);
          answers.add(Completer());
          return FakeEmbedRun(answers.last);
        },
      );
      addTearDown(search.dispose);
      return search;
    }

    Float32List at(double x, double y) => Float32List.fromList([x, y]);

    test('passages and questions reach the model as it expects', () async {
      final search = await service('multilingual-e5-small-q8_0.gguf');
      final indexed = search.index('b');
      while (answers.isEmpty) {
        await Future<void>.delayed(const Duration(milliseconds: 1));
      }
      answers.single.complete([at(1, 0), at(0, 1)]);
      expect(await indexed, 2);
      final hits = search.search('loaves', bookId: 'b');
      while (answers.length < 2) {
        await Future<void>.delayed(const Duration(milliseconds: 1));
      }
      answers.last.complete([at(0.1, 1)]);
      expect((await hits).first.passage.text, 'Bread');
      expect(asked, [
        ['passage: Ships', 'passage: Bread'],
        ['query: loaves'],
      ]);
    });

    test('cancelling stores no index', () async {
      final search = await service('minilm.gguf');
      final indexed = search.index('b');
      while (answers.isEmpty) {
        await Future<void>.delayed(const Duration(milliseconds: 1));
      }
      expect(asked.single, ['Ships', 'Bread']);
      expect(search.progress, 0.5);
      search.cancel();
      await expectLater(indexed, throwsStateError);
      expect(await search.state('b'), PassageIndexState.none);
      expect(search.indexing, isNull);
      expect(search.progress, isNull);

      final early = search.index('b');
      search.cancel();
      await expectLater(early, throwsStateError);
      expect(answers, hasLength(1), reason: 'no run was started');
    });
  });

  testWidgets('the sheet offers models and remembers the choice', (
    tester,
  ) async {
    final store = models();
    await tester.runAsync(() async {
      await folder.create();
      await File('${folder.path}/ggml-tiny-q5_1.bin').writeAsBytes(weights);
    });
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () =>
                showPhoneTranscriberSetup(context, h.settings, store),
            child: const Text('open'),
          ),
        ),
      ),
    );
    // Files are read and deleted for real, so wait for what must follow.
    Future<void> tap(Finder target, bool Function() done) async {
      await tester.runAsync(() => tester.tap(target));
      for (var i = 0; i < 500 && !done(); i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 10)),
        );
        await tester.pump();
      }
      await tester.pumpAndSettle();
    }

    int downloads() => find.byIcon(Icons.download).evaluate().length;

    await tap(find.text('open'), () => downloads() == 2);
    expect(find.textContaining('82 MB'), findsOneWidget);
    expect(find.byIcon(Icons.download), findsNWidgets(2));
    await tap(
      find.byKey(const Key('speech-model-ggml-tiny-q5_1.bin')),
      () => h.settings.transcriberSetup.model != '',
    );
    expect(h.settings.transcriberSetup.model, 'ggml-tiny-q5_1.bin');
    await tester.enterText(find.byKey(const Key('asr-language')), 'german');
    await tester.pump();
    expect(find.textContaining('Use "auto"'), findsOneWidget);
    expect(h.settings.transcriberSetup.language, 'auto');
    await tester.enterText(find.byKey(const Key('asr-language')), 'DE');
    await tester.pump();
    expect(h.settings.transcriberSetup.language, 'de');
    await tap(find.byTooltip('Delete Small'), () => downloads() == 3);
    expect(h.settings.transcriberSetup.model, '');
    expect(find.byIcon(Icons.download), findsNWidgets(3));
  });
}
