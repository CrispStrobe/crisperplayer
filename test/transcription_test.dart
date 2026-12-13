import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crisperplayer/services/db/app_database.dart';
import 'package:crisperplayer/services/podcast/podcast_extras.dart';
import 'package:crisperplayer/services/transcription/transcription_service.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';

import 'support/playback_harness.dart';

/// CrispASR's `-oj` output, as the real binary writes it (trimmed).
String asrJson(List<(int, int, String)> segments, {String language = 'en'}) =>
    jsonEncode({
      'model': {'type': 'tiny'},
      'result': {'language': language},
      'transcription': [
        for (final (from, to, text) in segments)
          {
            'timestamps': {'from': '', 'to': ''},
            'offsets': {'from': from, 'to': to},
            'text': ' $text',
          },
      ],
    });

/// A stand-in for the crispasr process: writes `<-of>.json` for each input
/// file from [outputs] and exits, or waits until killed.
class FakeAsr {
  final Map<String, String> outputs;
  final bool hang;
  final int exitCode;
  final calls = <List<String>>[];
  final killed = Completer<void>();
  FakeAsr(this.outputs, {this.hang = false, this.exitCode = 0});

  Future<Process> start(String executable, List<String> args) async {
    calls.add(args);
    final input = args[args.indexOf('-f') + 1];
    final out = args[args.indexOf('-of') + 1];
    final process = _FakeProcess(this);
    if (!hang) {
      final text = outputs[input.split('/').last];
      if (text != null && exitCode == 0) {
        await File('$out.json').writeAsString(text);
      }
      process.finish(exitCode, stderr: exitCode == 0 ? '' : 'error: bad model');
    }
    return process;
  }
}

class _FakeProcess implements Process {
  final FakeAsr owner;
  final _exit = Completer<int>();
  final _stderr = StreamController<List<int>>();
  final _stdout = StreamController<List<int>>();
  _FakeProcess(this.owner);

  void finish(int code, {String stderr = ''}) {
    if (_exit.isCompleted) return;
    if (stderr.isNotEmpty) _stderr.add(utf8.encode('$stderr\n'));
    _stderr.close();
    _stdout.close();
    _exit.complete(code);
  }

  @override
  Future<int> get exitCode => _exit.future;
  @override
  Stream<List<int>> get stderr => _stderr.stream;
  @override
  Stream<List<int>> get stdout => _stdout.stream;
  @override
  bool kill([ProcessSignal signal = ProcessSignal.sigterm]) {
    if (!owner.killed.isCompleted) owner.killed.complete();
    finish(-15);
    return true;
  }

  @override
  int get pid => 1;
  @override
  IOSink get stdin => throw UnimplementedError();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late PlaybackHarness h;
  late Directory files;
  late File program, model;
  late Directory scratch;

  Future<void> audioBook(String id, List<int> seconds) async {
    final paths = [
      for (var i = 0; i < seconds.length; i++) '${files.path}/$id-$i.m4a',
    ];
    for (final p in paths) {
      await File(p).writeAsBytes([0]);
    }
    await h.db.upsertBook(
      BooksCompanion.insert(
        id: id,
        title: id,
        filePathsJson: AppDatabase.encodePaths(paths),
        addedAtMs: 0,
      ),
    );
    await h.db.replaceTracks(id, [
      for (var i = 0; i < paths.length; i++)
        BookTracksCompanion.insert(
          bookId: id,
          trackIndex: i,
          filePath: paths[i],
          durationMs: Value(seconds[i] * 1000),
        ),
    ]);
  }

  TranscriptionService service(FakeAsr asr, {String language = 'auto'}) =>
      TranscriptionService(
        db: h.db,
        setup: () => TranscriberSetup(
          executable: program.path,
          model: model.path,
          language: language,
        ),
        start: asr.start,
        scratch: () async => scratch.createTemp('job'),
      );

  Future<List<TranscriptCue>> stored(String id) async {
    final row = await (h.db.select(
      h.db.transcripts,
    )..where((t) => t.bookId.equals(id))).getSingleOrNull();
    if (row == null) return const [];
    return [
      for (final c in jsonDecode(row.cuesJson) as List)
        ?TranscriptCue.fromJson(c),
    ];
  }

  setUp(() async {
    h = PlaybackHarness();
    await h.init();
    files = await h.root.createTemp('audio');
    scratch = await h.root.createTemp('scratch');
    program = await File('${files.path}/crispasr').writeAsString('');
    model = await File('${files.path}/ggml-tiny.bin').writeAsString('');
  });
  tearDown(() => h.dispose());

  test('parses CrispASR JSON into book time', () {
    final parsed = parseCrispAsrJson(
      asrJson([(0, 4960, 'The keeper  counted\nships.'), (5000, 5000, ' ')]),
      const Duration(seconds: 60),
    );
    expect(parsed.language, 'en');
    expect(parsed.cues.single.start, const Duration(milliseconds: 60000));
    expect(parsed.cues.single.end, const Duration(milliseconds: 64960));
    expect(parsed.cues.single.text, 'The keeper counted ships.');
    expect(() => parseCrispAsrJson('[]', Duration.zero), throwsFormatException);
  });

  test('transcribes every track, shifted into book time', () async {
    await audioBook('b', [60, 90]);
    final asr = FakeAsr({
      'b-0.m4a': asrJson([(1000, 4000, 'First passage.')]),
      'b-1.m4a': asrJson([(2000, 5000, 'Second passage.')], language: 'de'),
    });
    final asrService = service(asr);
    expect(await asrService.transcribe('b'), 2);
    final cues = await stored('b');
    expect(
      [for (final c in cues) (c.start.inSeconds, c.text)],
      [(1, 'First passage.'), (62, 'Second passage.')],
    );
    expect(asr.calls.first, containsAllInOrder(['-m', model.path]));
    expect(asr.calls.first, containsAllInOrder(['-l', 'auto', '-oj']));
    expect(await asrService.transcriptKind('b'), 'generated');
    final row = await h.db.select(h.db.transcripts).getSingle();
    expect(row.sourceUrl, 'crispasr:ggml-tiny.bin');
    expect(row.language, 'en');
    expect(scratch.listSync(), isEmpty, reason: 'temporary output removed');
    expect(asrService.isRunning, isFalse);

    expect(await asrService.deleteGenerated('b'), isTrue);
    expect(await stored('b'), isEmpty);
  });

  test(
    'cancelling stops the process, stores nothing and leaves playback usable',
    () async {
      await audioBook('long', [600]);
      await h.book('play', [120]);
      await h.playback.loadBook('play');
      await h.playback.play();
      await h.flush();
      final asr = FakeAsr(const {}, hang: true);
      final asrService = service(asr);
      final running = asrService.transcribe('long');
      while (asr.calls.isEmpty) {
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }
      expect(asrService.job?.bookId, 'long');
      // Playback and bookmarks work while it runs.
      h.backend.move(const Duration(seconds: 30));
      await h.flush();
      final bookmark = await h.playback.addManualBookmark(title: 'During');
      asrService.cancel();
      await expectLater(running, throwsA(isA<TranscriptionCancelled>()));
      await asr.killed.future;
      expect(await stored('long'), isEmpty);
      expect(asrService.isRunning, isFalse);
      expect(scratch.listSync(), isEmpty);
      expect(h.backend.playing, isTrue);
      expect((await h.playback.bookmarks.forBook('play')).single.id, bookmark);
      // A new run can start afterwards.
      final again = service(
        FakeAsr({
          'long-0.m4a': asrJson([(0, 1000, 'Done.')]),
        }),
      );
      expect(await again.transcribe('long'), 1);
    },
    timeout: const Timeout(Duration(seconds: 20)),
  );

  test('a publisher transcript is kept and never overwritten', () async {
    await audioBook('pod', [60]);
    await h.db
        .into(h.db.transcripts)
        .insert(
          TranscriptsCompanion.insert(
            bookId: 'pod',
            sourceUrl: const Value('https://example.com/t.vtt'),
            cuesJson: jsonEncode([
              const TranscriptCue(
                Duration.zero,
                Duration(seconds: 1),
                'Hi',
              ).toJson(),
            ]),
          ),
        );
    final asr = FakeAsr({
      'pod-0.m4a': asrJson([(0, 1, 'x')]),
    });
    final asrService = service(asr);
    await expectLater(asrService.transcribe('pod'), throwsStateError);
    expect(asr.calls, isEmpty);
    expect(await asrService.deleteGenerated('pod'), isFalse);
    expect((await stored('pod')).single.text, 'Hi');
  });

  test('refuses missing setup, streamed audio and reports failures', () async {
    await audioBook('ok', [60]);
    final broken = TranscriptionService(
      db: h.db,
      setup: () => const TranscriberSetup(executable: '', model: ''),
    );
    await expectLater(broken.transcribe('ok'), throwsStateError);

    await h.db.upsertBook(
      BooksCompanion.insert(
        id: 'remote',
        title: 'remote',
        filePathsJson: AppDatabase.encodePaths(['crisper-remote://abs/c/1']),
        addedAtMs: 0,
      ),
    );
    await h.db.replaceTracks('remote', [
      BookTracksCompanion.insert(
        bookId: 'remote',
        trackIndex: 0,
        filePath: 'crisper-remote://abs/c/1',
      ),
    ]);
    final asr = FakeAsr(const {});
    await expectLater(
      service(asr).transcribe('remote'),
      throwsA(
        isA<StateError>().having(
          (e) => e.message,
          'message',
          contains('Download'),
        ),
      ),
    );

    final failing = FakeAsr({'ok-0.m4a': '{}'}, exitCode: 3);
    await expectLater(
      service(failing).transcribe('ok'),
      throwsA(
        isA<StateError>().having(
          (e) => e.message,
          'message',
          'CrispASR stopped with code 3: error: bad model',
        ),
      ),
    );
    await expectLater(
      service(FakeAsr(const {}), language: 'en; rm').transcribe('ok'),
      throwsStateError,
    );
    expect(await stored('ok'), isEmpty);
  });
}
