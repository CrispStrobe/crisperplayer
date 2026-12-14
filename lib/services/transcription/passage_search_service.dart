import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:crisper_speech/crisper_speech.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';

import '../db/app_database.dart';
import '../podcast/podcast_extras.dart';
import 'speech_models.dart';
import 'transcription_service.dart' show ProcessStarter;

/// Starts the embedder built into the phone apps; replaceable in tests.
typedef EmbedStarter =
    EmbedRun Function({required String model, required List<String> texts});

/// On a computer, the user's own CrispEmbed program and text-embedding model,
/// by path. On a phone the embedder is built in and [model] names a file.
class EmbedderSetup {
  final String executable;
  final String model;

  const EmbedderSetup({required this.executable, required this.model});

  bool get isComplete => executable.isNotEmpty && model.isNotEmpty;

  String get modelName => model.split(RegExp(r'[\\/]')).last;

  /// What the model expects in front of a question and of a passage, or null
  /// for models trained without it. From CrispEmbed's table, by file name.
  ({String query, String passage})? get prefixes {
    final name = modelName.toLowerCase();
    bool has(String pattern) => name.contains(RegExp(pattern));
    const instruction =
        'Represent this sentence for searching relevant passages: ';
    if (has('bge-') && !has('reranker|m3')) {
      return (query: instruction, passage: '');
    }
    if (has(r'\be5\b') || has('most-embed-de')) {
      return (query: 'query: ', passage: 'passage: ');
    }
    if (has('arctic-embed')) {
      return (query: has('-v2') ? 'query: ' : instruction, passage: '');
    }
    if (has('nomic-(embed|v2)')) {
      return (query: 'search_query: ', passage: 'search_document: ');
    }
    if (has('jina-v5')) return (query: 'Query: ', passage: 'Passage: ');
    if (has('f2llm-v2')) {
      return (
        query:
            'Instruct: Given a question, retrieve passages that can help '
            'answer the question.\nQuery: ',
        passage: '',
      );
    }
    if (has(r'lfm2(\.5)?-(embed|colbert)')) {
      return (query: 'query: ', passage: 'document: ');
    }
    return null;
  }

  /// What an index was made with. Earlier, CrispEmbed treated passages as
  /// questions, so books indexed with such a model are indexed again.
  String get indexedWith =>
      prefixes == null ? modelName : '$modelName, passage prefix';
}

/// A stretch of a transcript, searched as one unit.
class Passage {
  final Duration start;
  final Duration end;
  final String text;
  const Passage(this.start, this.end, this.text);
}

class PassageHit {
  final String bookId;
  final Passage passage;
  final double score;
  const PassageHit(this.bookId, this.passage, this.score);

  Map<String, Object?> toJson() => {
    'bookId': bookId,
    'startMs': passage.start.inMilliseconds,
    'endMs': passage.end.inMilliseconds,
    'text': passage.text,
    'score': double.parse(score.toStringAsFixed(4)),
  };
}

/// Whether a book's index is missing, current, or built from an older
/// transcript or another model.
enum PassageIndexState { none, current, stale }

/// Joins neighbouring cues into passages of about [window], so a search
/// finds a thought rather than half a sentence. A passage never spans a gap
/// longer than [maxGap] (a chapter break or silence).
List<Passage> buildPassages(
  List<TranscriptCue> cues, {
  Duration window = const Duration(seconds: 30),
  Duration maxGap = const Duration(seconds: 10),
}) {
  final passages = <Passage>[];
  final words = <String>[];
  Duration? start;
  var end = Duration.zero;
  void flush() {
    if (start != null && words.isNotEmpty) {
      passages.add(Passage(start!, end, words.join(' ')));
    }
    words.clear();
    start = null;
  }

  for (final cue in cues) {
    final text = cue.text.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (text.isEmpty) continue;
    if (start != null && cue.start - end > maxGap) flush();
    start ??= cue.start;
    words.add(text);
    end = cue.end;
    if (end - start! >= window) flush();
  }
  flush();
  return passages;
}

/// Cosine similarity; 0 for mismatched or empty vectors.
double cosine(Float32List a, Float32List b) {
  if (a.length != b.length || a.isEmpty) return 0;
  var dot = 0.0, na = 0.0, nb = 0.0;
  for (var i = 0; i < a.length; i++) {
    dot += a[i] * b[i];
    na += a[i] * a[i];
    nb += b[i] * b[i];
  }
  if (na == 0 || nb == 0) return 0;
  return dot / (math.sqrt(na) * math.sqrt(nb));
}

/// Reads `crispembed --json` dense output: `[{"text": …, "embedding": […]}]`.
List<Float32List> parseCrispEmbedJson(String text) {
  final decoded = jsonDecode(text);
  if (decoded is! List) {
    throw const FormatException('Unexpected CrispEmbed output');
  }
  return [
    for (final item in decoded)
      if (item is Map && item['embedding'] is List)
        Float32List.fromList([
          for (final v in item['embedding'] as List) (v as num).toDouble(),
        ]),
  ];
}

class _BookIndex {
  final String model;
  final String transcript;
  final List<Passage> passages;
  final List<Float32List> vectors;
  _BookIndex(this.model, this.transcript, this.passages, this.vectors);
}

/// Search a book's transcript by meaning (CP-12): passages are embedded on
/// this device with CrispEmbed, and the vectors stay in a file beside the
/// library. Nothing is sent anywhere.
class PassageSearchService extends ChangeNotifier {
  final AppDatabase db;
  final EmbedderSetup Function() setup;
  final ProcessStarter _start;
  final Future<Directory> Function() storeDir;
  final Future<Directory> Function() _scratch;

  /// Set on phones, where no separate program can run.
  final SpeechModels? models;
  final EmbedStarter _embedder;

  PassageSearchService({
    required this.db,
    required this.setup,
    required this.storeDir,
    ProcessStarter? start,
    Future<Directory> Function()? scratch,
    this.models,
    EmbedStarter? embedder,
  }) : _start = start ?? Process.start,
       _embedder = embedder ?? CrisperSpeech.embed,
       _scratch =
           scratch ?? (() => Directory.systemTemp.createTemp('crisp-embed-'));

  final _cache = <String, _BookIndex>{};
  String? _indexing;
  Process? _process;
  EmbedRun? _run;
  int _total = 0;

  /// How much of the book being indexed is done, where that is known.
  double? get progress =>
      _run == null || _total == 0 ? null : _run!.done / _total;
  bool _cancelled = false;
  bool _disposed = false;

  /// The book being indexed, if any.
  String? get indexing => _indexing;

  static bool get supported =>
      !kIsWeb &&
      (Platform.isMacOS ||
          Platform.isLinux ||
          Platform.isWindows ||
          CrisperSpeech.available);

  /// Whether a model (and on a computer the program) was chosen.
  bool get isSetUp => models == null ? setup().isComplete : setup().model != '';

  Future<File> _file(String bookId) async {
    final dir = await storeDir();
    final name = base64Url.encode(utf8.encode(bookId)).replaceAll('=', '');
    return File(
      '${dir.path}${Platform.pathSeparator}passages'
      '${Platform.pathSeparator}$name.json',
    );
  }

  Future<Transcript?> _transcript(String bookId) => (db.select(
    db.transcripts,
  )..where((t) => t.bookId.equals(bookId))).getSingleOrNull();

  static String _hash(String cuesJson) =>
      sha256.convert(utf8.encode(cuesJson)).toString();

  Future<_BookIndex?> _load(String bookId) async {
    final cached = _cache[bookId];
    if (cached != null) return cached;
    final file = await _file(bookId);
    if (!await file.exists()) return null;
    try {
      final json = jsonDecode(await file.readAsString()) as Map;
      final dim = json['dim'] as int;
      final raw = base64.decode(json['vectors'] as String);
      final all = raw.buffer.asFloat32List(
        raw.offsetInBytes,
        raw.lengthInBytes ~/ 4,
      );
      final passages = [
        for (final p in json['passages'] as List)
          Passage(
            Duration(milliseconds: p['s'] as int),
            Duration(milliseconds: p['e'] as int),
            p['t'] as String,
          ),
      ];
      if (all.length != passages.length * dim) return null;
      final index = _BookIndex(
        json['model'] as String,
        json['transcript'] as String,
        passages,
        [
          for (var i = 0; i < passages.length; i++)
            Float32List.sublistView(all, i * dim, (i + 1) * dim),
        ],
      );
      _cache[bookId] = index;
      return index;
    } catch (_) {
      return null; // A damaged index is rebuilt, never trusted.
    }
  }

  Future<PassageIndexState> state(String bookId) async {
    final index = await _load(bookId);
    if (index == null) return PassageIndexState.none;
    final row = await _transcript(bookId);
    if (row == null) return PassageIndexState.stale;
    return index.transcript == _hash(row.cuesJson) &&
            index.model == setup().indexedWith
        ? PassageIndexState.current
        : PassageIndexState.stale;
  }

  void _check(EmbedderSetup config) {
    if (!supported) {
      throw UnsupportedError('This device cannot search by meaning.');
    }
    if (!isSetUp) {
      throw StateError(
        models == null
            ? 'Choose the CrispEmbed program and a model in Settings'
            : 'Choose a model in Settings, under Search by meaning',
      );
    }
  }

  Future<void> _checkFiles(EmbedderSetup config) async {
    final models = this.models;
    if (models == null && !await File(config.executable).exists()) {
      throw StateError('The CrispEmbed program was not found');
    }
    final model = models == null
        ? File(config.model)
        : await models.file(config.model);
    if (!await model.exists()) {
      throw StateError('The embedding model was not found');
    }
  }

  Future<List<Float32List>> _embedHere(
    EmbedderSetup config,
    List<String> texts, {
    required bool cancellable,
  }) async {
    final model = await models!.file(config.model);
    // Cancelled while the files were looked at, before there was a run.
    if (cancellable && _cancelled) throw StateError('Indexing cancelled');
    final run = _embedder(model: model.path, texts: texts);
    if (cancellable) {
      _run = run;
      _total = texts.length;
    }
    try {
      return await run.result;
    } on SpeechException catch (e) {
      throw StateError(e.cancelled ? 'Indexing cancelled' : e.message);
    } finally {
      if (cancellable) _run = null;
    }
  }

  /// Runs CrispEmbed over [texts] (one per line) and returns their vectors.
  Future<List<Float32List>> _embed(
    EmbedderSetup config,
    List<String> texts, {
    bool cancellable = false,
  }) async {
    // Only an index run can be cancelled: those are passages, not a question.
    final prefix = cancellable
        ? config.prefixes?.passage
        : config.prefixes?.query;
    if (models != null) {
      return _embedHere(config, [
        for (final text in texts) '${prefix ?? ''}$text',
      ], cancellable: cancellable);
    }
    final scratch = await _scratch();
    try {
      final input = File('${scratch.path}${Platform.pathSeparator}input.txt');
      // One passage per line: CrispEmbed reads lines and skips empty ones.
      await input.writeAsString(
        texts.map((t) => t.replaceAll(RegExp(r'[\r\n]+'), ' ')).join('\n'),
      );
      final process = await _start(config.executable, [
        '-m',
        config.model,
        '-f',
        input.path,
        '--json',
        // Left alone, CrispEmbed takes every text for a question.
        if (prefix != null) ...['--prefix', prefix],
      ]);
      if (cancellable) _process = process;
      final tail = <String>[];
      final stderrDone = process.stderr
          .transform(utf8.decoder)
          .transform(const LineSplitter())
          .listen((line) {
            tail.add(line);
            if (tail.length > 8) tail.removeAt(0);
          })
          .asFuture<void>();
      final out = StringBuffer();
      final stdoutDone = process.stdout
          .transform(utf8.decoder)
          .listen(out.write)
          .asFuture<void>();
      final code = await process.exitCode;
      await Future.wait([stderrDone, stdoutDone]).catchError((_) => const []);
      if (cancellable) {
        _process = null;
        if (_cancelled) throw StateError('Indexing cancelled');
      }
      if (code != 0) {
        throw StateError(
          'CrispEmbed stopped with code $code'
          '${tail.isEmpty ? '' : ': ${tail.last}'}',
        );
      }
      final vectors = parseCrispEmbedJson(out.toString());
      if (vectors.length != texts.length ||
          vectors.any((v) => v.isEmpty || v.length != vectors.first.length)) {
        throw StateError(
          'CrispEmbed returned ${vectors.length} vectors for '
          '${texts.length} passages; is the model a text-embedding model?',
        );
      }
      return vectors;
    } finally {
      if (cancellable) _process = null;
      try {
        await scratch.delete(recursive: true);
      } catch (_) {
        // A leftover temp folder is harmless.
      }
    }
  }

  /// Embeds the passages of [bookId]'s transcript and stores the index.
  /// Returns the number of passages.
  Future<int> index(String bookId) async {
    final config = setup();
    _check(config);
    if (_indexing != null) throw StateError('Indexing is already running');
    _cancelled = false;
    _indexing = bookId;
    _notify();
    try {
      await _checkFiles(config);
      final row = await _transcript(bookId);
      if (row == null) {
        throw StateError('This book has no transcript; transcribe it first');
      }
      final passages = buildPassages([
        for (final c in jsonDecode(row.cuesJson) as List)
          ?TranscriptCue.fromJson(c),
      ]);
      if (passages.isEmpty) throw StateError('The transcript is empty');
      final vectors = await _embed(config, [
        for (final p in passages) p.text,
      ], cancellable: true);
      final dim = vectors.first.length;
      final all = Float32List(dim * vectors.length);
      for (var i = 0; i < vectors.length; i++) {
        all.setAll(i * dim, vectors[i]);
      }
      final file = await _file(bookId);
      await file.parent.create(recursive: true);
      final tmp = File('${file.path}.tmp');
      await tmp.writeAsString(
        jsonEncode({
          'version': 1,
          'bookId': bookId,
          'model': config.indexedWith,
          'transcript': _hash(row.cuesJson),
          'dim': dim,
          'passages': [
            for (final p in passages)
              {
                's': p.start.inMilliseconds,
                'e': p.end.inMilliseconds,
                't': p.text,
              },
          ],
          'vectors': base64.encode(all.buffer.asUint8List()),
        }),
      );
      await tmp.rename(file.path);
      _cache[bookId] = _BookIndex(
        config.indexedWith,
        _hash(row.cuesJson),
        passages,
        vectors,
      );
      return passages.length;
    } finally {
      _indexing = null;
      _notify();
    }
  }

  void cancel() {
    if (_indexing == null) return;
    _cancelled = true;
    _process?.kill();
    _run?.cancel();
  }

  /// Ids of books with an index on disk.
  Future<List<String>> indexedBooks() async {
    final dir = Directory(
      '${(await storeDir()).path}${Platform.pathSeparator}passages',
    );
    if (!await dir.exists()) return const [];
    final ids = <String>[];
    await for (final entry in dir.list()) {
      final name = entry.uri.pathSegments.last;
      if (!name.endsWith('.json')) continue;
      var encoded = name.substring(0, name.length - 5);
      encoded += '=' * ((4 - encoded.length % 4) % 4);
      try {
        ids.add(utf8.decode(base64Url.decode(encoded)));
      } catch (_) {
        // Not one of ours.
      }
    }
    ids.sort();
    return ids;
  }

  /// The passages closest in meaning to [query], best first. With [bookId]
  /// only that book is searched; otherwise every indexed book whose index
  /// matches the current model. Stale indexes still answer: the passage
  /// times may be off if the transcript changed, so they are reported.
  Future<List<PassageHit>> search(
    String query, {
    String? bookId,
    int limit = 10,
  }) async {
    final config = setup();
    _check(config);
    final q = query.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (q.isEmpty) return const [];
    await _checkFiles(config);
    final books = bookId == null ? await indexedBooks() : [bookId];
    final indexes = <String, _BookIndex>{};
    for (final id in books) {
      final index = await _load(id);
      if (index != null && index.model == config.indexedWith) {
        indexes[id] = index;
      }
    }
    if (indexes.isEmpty) {
      throw StateError(
        bookId == null
            ? 'No book is indexed with ${config.modelName} yet'
            : 'This book is not indexed with ${config.modelName} yet',
      );
    }
    final vector = (await _embed(config, [q])).single;
    final hits = <PassageHit>[];
    for (final MapEntry(key: id, value: index) in indexes.entries) {
      for (var i = 0; i < index.passages.length; i++) {
        hits.add(
          PassageHit(id, index.passages[i], cosine(vector, index.vectors[i])),
        );
      }
    }
    hits.sort((a, b) => b.score.compareTo(a.score));
    return hits.take(limit).toList();
  }

  /// Removes a book's index, for example after its transcript was deleted.
  Future<bool> delete(String bookId) async {
    _cache.remove(bookId);
    final file = await _file(bookId);
    final existed = await file.exists();
    if (existed) await file.delete();
    _notify();
    return existed;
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
