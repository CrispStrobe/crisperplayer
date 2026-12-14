import 'dart:async';
import 'dart:io';

import 'package:crisper_speech/crisper_speech.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Whisper models on the phone, in a folder of the app. The settings keep only
/// a file name, because iOS moves the app's folders when it updates the app.
class SpeechModels extends ChangeNotifier {
  SpeechModels({required this.directory, http.Client Function()? client})
    : _client = client ?? http.Client.new;

  /// The app's own folder; null where no recognizer is built in.
  static SpeechModels? forPhone() => !CrisperSpeech.available
      ? null
      : SpeechModels(
          directory: () async => Directory(
            p.join(
              (await getApplicationSupportDirectory()).path,
              'speech-models',
            ),
          ),
        );

  final Future<Directory> Function() directory;
  final http.Client Function() _client;
  http.Client? _active;
  bool _cancelled = false;

  /// The file being downloaded, and how much of it has arrived.
  String? get downloading => _downloading;
  String? _downloading;
  double get progress => _progress;
  double _progress = 0;

  Future<File> file(String name) async =>
      File(p.join((await directory()).path, p.basename(name)));

  /// The names of the models that are here.
  Future<List<String>> installed() async {
    final folder = await directory();
    if (!await folder.exists()) return const [];
    return [
      await for (final entry in folder.list())
        if (entry is File && !entry.path.endsWith('.part'))
          p.basename(entry.path),
    ]..sort();
  }

  /// Fetches [model] and checks it. Returns false if it was cancelled.
  Future<bool> download(SpeechModel model) async {
    if (_downloading != null) throw StateError('A download is running');
    _downloading = model.file;
    _progress = 0;
    _cancelled = false;
    notifyListeners();
    final target = await file(model.file);
    final part = File('${target.path}.part');
    final client = _active = _client();
    IOSink? sink;
    try {
      await target.parent.create(recursive: true);
      final response = await client
          .send(http.Request('GET', model.url))
          .timeout(const Duration(seconds: 30));
      if (response.statusCode != 200) {
        throw HttpException('The server answered ${response.statusCode}');
      }
      sink = part.openWrite();
      final digest = _DigestSink();
      final hash = sha256.startChunkedConversion(digest);
      var received = 0;
      await for (final data in response.stream.timeout(
        const Duration(seconds: 60),
      )) {
        if (_cancelled) return false;
        received += data.length;
        if (received > model.bytes) break;
        sink.add(data);
        hash.add(data);
        final progress = received / model.bytes;
        if (progress - _progress >= 0.01) {
          await sink.flush();
          _progress = progress;
          notifyListeners();
        }
      }
      hash.close();
      await sink.close();
      sink = null;
      if (_cancelled) return false;
      if (received != model.bytes || '${digest.value}' != model.sha256) {
        throw StateError('The download was incomplete or changed. Try again.');
      }
      await part.rename(target.path);
      await CrisperSpeech.excludeFromBackup(target.path);
      return true;
    } catch (_) {
      if (_cancelled) return false;
      rethrow;
    } finally {
      client.close();
      _active = null;
      _downloading = null;
      await sink?.close().catchError((_) {});
      if (await part.exists()) await part.delete();
      notifyListeners();
    }
  }

  void cancel() {
    _cancelled = true;
    _active?.close();
  }

  /// Copies a model the user chose into the app.
  Future<String> add(String path) async {
    final source = File(path);
    final head = await source
        .openRead(0, 4)
        .fold<List<int>>([], (all, part) => all..addAll(part));
    // "ggml" as a little-endian number, or a GGUF file.
    final magic = String.fromCharCodes(head);
    if (magic != 'lmgg' && magic != 'GGUF') {
      throw StateError('This is not a Whisper model file (ggml-….bin)');
    }
    final target = await file(path);
    if (p.equals(source.path, target.path)) return p.basename(target.path);
    await target.parent.create(recursive: true);
    final part = File('${target.path}.part');
    try {
      await source.copy(part.path);
      await part.rename(target.path);
    } finally {
      if (await part.exists()) await part.delete();
    }
    await CrisperSpeech.excludeFromBackup(target.path);
    notifyListeners();
    return p.basename(target.path);
  }

  Future<void> delete(String name) async {
    final target = await file(name);
    if (await target.exists()) await target.delete();
    notifyListeners();
  }
}

class _DigestSink implements Sink<Digest> {
  Digest? value;
  @override
  void add(Digest data) => value = data;
  @override
  void close() {}
}
