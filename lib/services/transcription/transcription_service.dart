import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crisper_speech/crisper_speech.dart';
import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';

import '../db/app_database.dart';
import '../podcast/podcast_extras.dart';
import '../server/stream_locator.dart';
import 'speech_models.dart';

/// Starts the transcriber; replaceable in tests.
typedef ProcessStarter =
    Future<Process> Function(String executable, List<String> arguments);

/// Starts the recognizer built into the phone apps; replaceable in tests.
typedef SpeechStarter =
    SpeechRun Function({
      required String model,
      required String audio,
      String language,
    });

/// Where a generated transcript's `sourceUrl` starts, to tell it apart from
/// a publisher's transcript, which is never overwritten or deleted here.
const generatedTranscriptScheme = 'crispasr:';

/// On a computer, the user's own CrispASR executable and model: nothing is
/// bundled. On a phone, [model] names a file in [SpeechModels] and the
/// recognizer is built in. Either way the audio stays on this device.
class TranscriberSetup {
  final String executable;
  final String model;

  /// An ISO 639-1 code, or `auto` to let the model detect it.
  final String language;

  const TranscriberSetup({
    required this.executable,
    required this.model,
    this.language = 'auto',
  });

  bool get isComplete => executable.isNotEmpty && model.isNotEmpty;
}

class TranscriptionJob {
  final String bookId;
  final int track;
  final int tracks;

  /// 0..1 within the current track, where it is known.
  final double within;
  const TranscriptionJob(
    this.bookId,
    this.track,
    this.tracks, [
    this.within = 0,
  ]);

  double get progress => tracks == 0 ? 0 : (track + within) / tracks;
}

class TranscriptionCancelled implements Exception {
  @override
  String toString() => 'Transcription cancelled';
}

/// On-device transcription of a book's local audio with CrispASR (CP-11).
/// One book at a time; cancelling stops it and stores nothing.
class TranscriptionService extends ChangeNotifier {
  final AppDatabase db;
  final TranscriberSetup Function() setup;
  final ProcessStarter _start;
  final Future<Directory> Function() _scratch;

  /// Set on phones, where no separate program can run.
  final SpeechModels? models;
  final SpeechStarter _speech;

  TranscriptionService({
    required this.db,
    required this.setup,
    ProcessStarter? start,
    Future<Directory> Function()? scratch,
    this.models,
    SpeechStarter? speech,
  }) : _start = start ?? Process.start,
       _speech = speech ?? CrisperSpeech.start,
       _scratch =
           scratch ?? (() => Directory.systemTemp.createTemp('crisp-asr-'));

  TranscriptionJob? _job;
  Process? _process;
  SpeechRun? _run;
  bool _cancelled = false;
  bool _disposed = false;

  TranscriptionJob? get job => _job;
  bool get isRunning => _job != null;

  /// Whether this device can run a local transcriber at all.
  static bool get supported =>
      !kIsWeb &&
      (Platform.isMacOS ||
          Platform.isLinux ||
          Platform.isWindows ||
          CrisperSpeech.available);

  /// Whether a model (and on a computer the program) was chosen.
  bool get isSetUp => models == null ? setup().isComplete : setup().model != '';

  /// The book's transcript source: null (none), `generated` or `publisher`.
  Future<String?> transcriptKind(String bookId) async {
    final row = await _row(bookId);
    if (row == null) return null;
    return row.sourceUrl.startsWith(generatedTranscriptScheme)
        ? 'generated'
        : 'publisher';
  }

  Future<Transcript?> _row(String bookId) => (db.select(
    db.transcripts,
  )..where((t) => t.bookId.equals(bookId))).getSingleOrNull();

  /// Transcribes every track of [bookId] and stores the timed text in book
  /// time. Returns the number of cues.
  Future<int> transcribe(String bookId) async {
    if (!supported) {
      throw UnsupportedError('This device cannot transcribe.');
    }
    if (_job != null) throw StateError('A transcription is already running');
    final config = setup();
    final models = this.models;
    if (!isSetUp) {
      throw StateError(
        models == null
            ? 'Choose the CrispASR program and a model in Settings'
            : 'Choose a model in Settings, under On-device transcription',
      );
    }
    if (models == null && !await File(config.executable).exists()) {
      throw StateError('The CrispASR program was not found');
    }
    final model = models == null
        ? File(config.model)
        : await models.file(config.model);
    if (!await model.exists()) {
      throw StateError('The transcription model was not found');
    }
    if (!RegExp(r'^(auto|[a-z]{2,3})$').hasMatch(config.language)) {
      throw StateError('Invalid language');
    }
    if (await transcriptKind(bookId) == 'publisher') {
      throw StateError('This book already has the publisher\'s transcript');
    }
    final tracks = await db.tracksFor(bookId);
    if (tracks.isEmpty) throw StateError('Book has no files');
    for (final t in tracks) {
      if (StreamLocator.isLocator(t.filePath)) {
        throw StateError(
          'Download this book first; streamed audio stays on '
          'the server',
        );
      }
      if (!await File(t.filePath).exists()) {
        throw StateError('A file of this book is missing: ${t.filePath}');
      }
      if (tracks.length > 1 && t.durationMs == null) {
        throw StateError('Track lengths are unknown; play the book once first');
      }
    }

    _cancelled = false;
    _job = TranscriptionJob(bookId, 0, tracks.length);
    _notify();
    final scratch = await _scratch();
    try {
      final cues = <TranscriptCue>[];
      String language = config.language;
      var offset = Duration.zero;
      for (var i = 0; i < tracks.length; i++) {
        if (_cancelled) throw TranscriptionCancelled();
        final text = models == null
            ? await _runProgram(config, tracks[i].filePath, scratch, i)
            : await _runSpeech(model.path, tracks[i], language, i);
        final parsed = parseCrispAsrJson(text, offset);
        cues.addAll(parsed.cues);
        if (parsed.language != null && language == 'auto') {
          language = parsed.language!;
        }
        offset += Duration(milliseconds: tracks[i].durationMs ?? 0);
        _job = TranscriptionJob(bookId, i + 1, tracks.length);
        _notify();
      }
      if (_cancelled) throw TranscriptionCancelled();
      final name = config.model.split(RegExp(r'[\\/]')).last;
      await db
          .into(db.transcripts)
          .insertOnConflictUpdate(
            TranscriptsCompanion.insert(
              bookId: bookId,
              language: Value(language == 'auto' ? '' : language),
              sourceUrl: Value('$generatedTranscriptScheme$name'),
              cuesJson: jsonEncode([for (final c in cues) c.toJson()]),
            ),
          );
      return cues.length;
    } finally {
      _process = null;
      _job = null;
      _notify();
      try {
        await scratch.delete(recursive: true);
      } catch (_) {
        // A leftover temp folder is harmless; keep the real outcome.
      }
    }
  }

  Future<String> _runProgram(
    TranscriberSetup config,
    String audio,
    Directory scratch,
    int track,
  ) async {
    final out = '${scratch.path}${Platform.pathSeparator}track$track';
    final process = await _start(config.executable, [
      '-m',
      config.model,
      '-f',
      audio,
      '-l',
      config.language,
      '-oj',
      '-of',
      out,
      '-np',
    ]);
    _process = process;
    // Drain both pipes so the transcriber never blocks on a full buffer;
    // keep the tail of stderr for an error message.
    final tail = <String>[];
    final stderrDone = process.stderr
        .transform(utf8.decoder)
        .transform(const LineSplitter())
        .listen((line) {
          tail.add(line);
          if (tail.length > 8) tail.removeAt(0);
        })
        .asFuture<void>();
    final stdoutDone = process.stdout.drain<void>();
    final code = await process.exitCode;
    await Future.wait([stderrDone, stdoutDone]).catchError((_) => const []);
    _process = null;
    if (_cancelled) throw TranscriptionCancelled();
    if (code != 0) {
      throw StateError(
        'CrispASR stopped with code $code'
        '${tail.isEmpty ? '' : ': ${tail.last}'}',
      );
    }
    final file = File('$out.json');
    if (!await file.exists()) throw StateError('CrispASR wrote no result');
    return file.readAsString();
  }

  Future<String> _runSpeech(
    String model,
    BookTrack track,
    String language,
    int index,
  ) async {
    final run = _run = _speech(
      model: model,
      audio: track.filePath,
      language: language,
    );
    final length = track.durationMs ?? 0;
    final ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      final job = _job;
      if (job == null || length <= 0) return;
      _job = TranscriptionJob(
        job.bookId,
        index,
        job.tracks,
        (run.progress.inMilliseconds / length).clamp(0.0, 1.0),
      );
      _notify();
    });
    try {
      return await run.result;
    } on SpeechException catch (e) {
      if (e.cancelled || _cancelled) throw TranscriptionCancelled();
      throw StateError(e.message);
    } finally {
      ticker.cancel();
      _run = null;
    }
  }

  /// Stops the running transcription; nothing is stored.
  void cancel() {
    if (_job == null) return;
    _cancelled = true;
    _process?.kill();
    _run?.cancel();
  }

  /// Deletes a generated transcript. A publisher's transcript is kept.
  Future<bool> deleteGenerated(String bookId) async {
    final deleted =
        await (db.delete(db.transcripts)..where(
              (t) =>
                  t.bookId.equals(bookId) &
                  t.sourceUrl.like('$generatedTranscriptScheme%'),
            ))
            .go();
    _notify();
    return deleted > 0;
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    cancel();
    super.dispose();
  }
}

/// Reads CrispASR's `-oj` JSON (whisper.cpp layout): `transcription[]` with
/// millisecond `offsets`. Cue times are shifted by [offset] into book time.
({List<TranscriptCue> cues, String? language}) parseCrispAsrJson(
  String text,
  Duration offset,
) {
  final decoded = jsonDecode(text);
  if (decoded is! Map) {
    throw const FormatException('Unexpected CrispASR output');
  }
  final segments = decoded['transcription'];
  if (segments is! List) {
    throw const FormatException('CrispASR output has no transcription');
  }
  final cues = <TranscriptCue>[];
  for (final s in segments) {
    if (s is! Map) continue;
    final offsets = s['offsets'];
    final words = s['text'];
    if (offsets is! Map || words is! String) continue;
    final from = offsets['from'], to = offsets['to'];
    if (from is! num || to is! num || from < 0 || to < from) continue;
    final line = words.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (line.isEmpty) continue;
    cues.add(
      TranscriptCue(
        offset + Duration(milliseconds: from.round()),
        offset + Duration(milliseconds: to.round()),
        line,
      ),
    );
  }
  final result = decoded['result'];
  final language = result is Map && result['language'] is String
      ? result['language'] as String
      : null;
  return (cues: cues, language: language);
}
