import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:uuid/uuid.dart';

import 'command_speech_engine.dart';
import 'pdf_text.dart';
import 'text_document.dart';

export 'text_document.dart';

typedef Voice = ({String id, String name, String language});

/// The system's text-to-speech, as far as the app uses it.
abstract interface class SpeechEngine {
  /// Installed voices; empty when the platform offers none.
  Future<List<Voice>> voices();

  /// Speaks [text]; completes with true when it finished, false when it was
  /// stopped. [rate] is relative: 1.0 is the voice's normal speed.
  Future<bool> speak(String text, {String? voice, double rate = 1.0});

  Future<void> stop();
}

/// The platform speech channel implemented in the app's own Runner code:
/// AVSpeechSynthesizer on Apple platforms, TextToSpeech on Android.
class SystemSpeechEngine implements SpeechEngine {
  static const _channel = MethodChannel('com.crispstrobe.crisperplayer/speech');

  @override
  Future<List<Voice>> voices() async {
    try {
      final list = await _channel.invokeListMethod<Map>('voices') ?? const [];
      return [
        for (final v in list)
          (
            id: '${v['id']}',
            name: '${v['name'] ?? v['id']}',
            language: '${v['language'] ?? ''}',
          ),
      ];
    } on MissingPluginException {
      return const [];
    } on PlatformException {
      return const [];
    }
  }

  @override
  Future<bool> speak(String text, {String? voice, double rate = 1.0}) async =>
      await _channel.invokeMethod<bool>('speak', {
        'text': text,
        'voice': ?voice,
        'rate': rate,
      }) ??
      false;

  @override
  Future<void> stop() async {
    try {
      await _channel.invokeMethod<void>('stop');
    } on MissingPluginException {
      // Nothing is speaking.
    }
  }
}

/// One imported text and where reading stopped.
class ReadAloudItem {
  final String id;
  final TextDocument document;
  TextPosition position;
  String? voice;
  double rate;
  ReadAloudItem({
    required this.id,
    required this.document,
    this.position = TextPosition.start,
    this.voice,
    this.rate = 1.0,
  });
}

/// Imported texts and read-aloud playback (CP-10). Texts are kept as parsed
/// documents in app storage (`texts/<id>/`); each remembers its place,
/// voice and speed. The place is a sentence, so changing voice or speed
/// never moves it. Reading continues sentence by sentence and saves the
/// place after every sentence, so a restart resumes where it stopped.
class ReadAloudService extends ChangeNotifier {
  final Future<Directory> Function() storageDirectory;
  final SpeechEngine engine;
  final List<ReadAloudItem> items = [];
  ReadAloudItem? current;
  bool playing = false;
  String? message;
  List<Voice> _voices = const [];
  Future<void>? _loading;
  int _run = 0;

  ReadAloudService({required this.storageDirectory, SpeechEngine? engine})
    : engine =
          engine ?? CommandSpeechEngine.forPlatform() ?? SystemSpeechEngine();

  List<Voice> get voices => _voices;

  Future<Directory> _root() async =>
      Directory('${(await storageDirectory()).path}/texts');

  Future<void> init() => _loading ??= _load();
  Future<void> _load() async {
    final root = await _root();
    if (await root.exists()) {
      await for (final dir in root.list()) {
        if (dir is! Directory) continue;
        try {
          items.add(await _read(dir));
        } on Object {
          // A damaged entry is skipped, not fatal.
        }
      }
      items.sort((a, b) => a.document.title.compareTo(b.document.title));
    }
    _voices = await engine.voices();
    _notify();
  }

  Future<ReadAloudItem> _read(Directory dir) async {
    final document = TextDocument.fromJson(
      jsonDecode(await File('${dir.path}/document.json').readAsString())
          as Map<String, dynamic>,
    );
    final stateFile = File('${dir.path}/state.json');
    final state = await stateFile.exists()
        ? jsonDecode(await stateFile.readAsString()) as Map<String, dynamic>
        : const <String, dynamic>{};
    return ReadAloudItem(
      id: dir.uri.pathSegments.where((s) => s.isNotEmpty).last,
      document: document,
      position: state['position'] is Map
          ? TextPosition.fromJson(
              (state['position'] as Map).cast<String, dynamic>(),
            ).within(document)
          : TextPosition.start,
      voice: state['voice'] as String?,
      rate: (state['rate'] as num?)?.toDouble() ?? 1.0,
    );
  }

  Future<void> _saving = Future.value();

  /// Saves one item's place; saves run one at a time.
  Future<void> _save(ReadAloudItem item) {
    final state = jsonEncode({
      'position': item.position.toJson(),
      'voice': item.voice,
      'rate': item.rate,
    });
    final next = _saving.then((_) async {
      final file = File('${(await _root()).path}/${item.id}/state.json');
      if (!await file.parent.exists()) return; // removed meanwhile
      final temporary = File('${file.path}.tmp');
      await temporary.writeAsString(state, flush: true);
      await temporary.rename(file.path);
    });
    _saving = next.catchError((Object _) {});
    return next;
  }

  /// Imports an EPUB, PDF or plain-text file and returns its id.
  Future<String> import(File file) async {
    await init();
    final name = file.uri.pathSegments.last;
    final title = name.replaceFirst(RegExp(r'\.[^.]+$'), '');
    if (await file.length() > 200 * 1024 * 1024) {
      throw const FormatException('The file is too large.');
    }
    final lower = name.toLowerCase();
    final TextDocument document;
    if (lower.endsWith('.epub')) {
      document = TextDocument.epub(
        await file.readAsBytes(),
        fallbackTitle: title,
      );
    } else if (lower.endsWith('.pdf')) {
      final bytes = await file.readAsBytes();
      // Parsing a long PDF takes a moment; keep the interface responsive.
      document = await Isolate.run(
        () => PdfText.read(bytes, fallbackTitle: title),
      );
    } else if (lower.endsWith('.txt') || lower.endsWith('.md')) {
      document = TextDocument.plain(
        utf8.decode(await file.readAsBytes(), allowMalformed: true),
        title: title,
      );
    } else {
      throw const FormatException('Choose an EPUB, PDF or plain-text file.');
    }
    final id = const Uuid().v4();
    final dir = Directory('${(await _root()).path}/$id');
    await dir.create(recursive: true);
    await File(
      '${dir.path}/document.json',
    ).writeAsString(jsonEncode(document.toJson()), flush: true);
    final item = ReadAloudItem(id: id, document: document);
    await _save(item);
    items
      ..add(item)
      ..sort((a, b) => a.document.title.compareTo(b.document.title));
    _notify();
    return id;
  }

  Future<void> remove(String id) async {
    if (current?.id == id) await stop();
    items.removeWhere((i) => i.id == id);
    if (current?.id == id) current = null;
    final dir = Directory('${(await _root()).path}/$id');
    if (await dir.exists()) await dir.delete(recursive: true);
    _notify();
  }

  /// Opens a text at its saved place, checking its voice is still there.
  Future<void> open(String id) async {
    await init();
    if (current?.id != id) await stop();
    final item = items.firstWhere((i) => i.id == id);
    current = item;
    message = null;
    if (_voices.isEmpty) {
      message =
          'No system voice is available on this device, so this text cannot '
          'be read aloud here. You can still read it and keep your place.';
    } else if (item.voice != null && !_voices.any((v) => v.id == item.voice)) {
      message =
          'The chosen voice is no longer installed; the system voice is used '
          'instead.';
      item.voice = null;
      await _save(item);
    }
    _notify();
  }

  /// Reads from the current place until the end, a stop, or an error.
  Future<void> play() async {
    final item = current;
    if (item == null || playing || _voices.isEmpty) return;
    playing = true;
    final run = ++_run;
    _notify();
    try {
      while (playing && run == _run) {
        final p = item.position;
        final text = item
            .document
            .sections[p.section]
            .paragraphs[p.paragraph][p.sentence];
        final finished = await engine.speak(
          text,
          voice: item.voice,
          rate: item.rate,
        );
        if (!finished || run != _run) break;
        final next = _step(item.document, item.position, 1);
        if (next == null) {
          playing = false;
          break;
        }
        item.position = next;
        await _save(item);
        _notify();
      }
    } on PlatformException {
      message = 'The system voice stopped unexpectedly.';
    } on ProcessException {
      message = 'The system voice stopped unexpectedly.';
    } finally {
      if (run == _run) playing = false;
      _notify();
    }
  }

  Future<void> stop() async {
    _run++;
    final was = playing;
    playing = false;
    if (was) await engine.stop();
    _notify();
  }

  /// Moves by sentences, paragraphs or sections; speech restarts there.
  Future<void> move({
    int sentences = 0,
    int paragraphs = 0,
    int sections = 0,
  }) async {
    final item = current;
    if (item == null) return;
    final resume = playing;
    await stop();
    var p = item.position;
    final d = item.document;
    if (sections != 0) {
      final s = (p.section + sections).clamp(0, d.sections.length - 1);
      p = TextPosition(s, 0, 0);
    } else if (paragraphs != 0) {
      p = _paragraphStep(d, p, paragraphs) ?? p;
    } else if (sentences != 0) {
      p = _step(d, p, sentences) ?? p;
    }
    item.position = p;
    await _save(item);
    _notify();
    if (resume) unawaited(play());
  }

  /// Jumps to a place, e.g. a tapped paragraph.
  Future<void> seek(TextPosition position) async {
    final item = current;
    if (item == null) return;
    final resume = playing;
    await stop();
    item.position = position.within(item.document);
    await _save(item);
    _notify();
    if (resume) unawaited(play());
  }

  /// Changes voice or speed; the place stays the same sentence.
  Future<void> configure({
    String? voice,
    double? rate,
    bool clearVoice = false,
  }) async {
    final item = current;
    if (item == null) return;
    final resume = playing;
    await stop();
    if (clearVoice) item.voice = null;
    if (voice != null) item.voice = voice;
    if (rate != null) item.rate = rate.clamp(0.5, 2.0);
    await _save(item);
    _notify();
    if (resume) unawaited(play());
  }

  static TextPosition? _step(TextDocument d, TextPosition p, int by) {
    var s = p.section, para = p.paragraph, n = p.sentence + by;
    while (true) {
      final sentences = d.sections[s].paragraphs[para];
      if (n >= 0 && n < sentences.length) return TextPosition(s, para, n);
      if (n >= sentences.length) {
        n -= sentences.length;
        para++;
        if (para >= d.sections[s].paragraphs.length) {
          para = 0;
          s++;
          if (s >= d.sections.length) return null;
        }
      } else {
        para--;
        if (para < 0) {
          s--;
          if (s < 0) return null;
          para = d.sections[s].paragraphs.length - 1;
        }
        n += d.sections[s].paragraphs[para].length;
      }
    }
  }

  static TextPosition? _paragraphStep(TextDocument d, TextPosition p, int by) {
    var s = p.section, para = p.paragraph + by;
    while (para < 0 || para >= d.sections[s].paragraphs.length) {
      if (para < 0) {
        if (s == 0) return const TextPosition(0, 0, 0);
        s--;
        para += d.sections[s].paragraphs.length;
      } else {
        para -= d.sections[s].paragraphs.length;
        s++;
        if (s >= d.sections.length) return null;
      }
    }
    return TextPosition(s, para, 0);
  }

  bool _disposed = false;

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _run++; // ends any reading loop
    super.dispose();
  }

  Future<void> shutdown() async {
    await stop();
    dispose();
  }
}
