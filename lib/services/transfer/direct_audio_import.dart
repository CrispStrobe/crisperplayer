import 'dart:async';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;

import '../../utils/folder_import.dart';
import '../library_service.dart';

class DirectAudioImportException implements Exception {
  final String message;
  const DirectAudioImportException(this.message);
  @override
  String toString() => message;
}

/// One finite download. The signed locator lives only in the HTTP request.
/// Import uses a fixed local basename, even when a token appears in the URL path.
class DirectAudioImport {
  final LibraryService library;
  final http.Client Function() _newClient;
  final Directory? temporaryDirectory;
  final int maxBytes;
  final Duration timeout;
  final Duration maxDuration;

  /// Podcast enclosures usually pass through measurement prefixes to a CDN
  /// on another host. Each hop must still be HTTPS without credentials.
  final bool allowCrossOriginRedirects;
  final _abort = Completer<void>();
  http.Client? _client;
  bool _started = false;
  bool _transferring = false;
  bool _timedOut = false;

  DirectAudioImport(
    this.library, {
    http.Client Function()? clientFactory,
    this.temporaryDirectory,
    this.maxBytes = 2 * 1024 * 1024 * 1024,
    this.timeout = const Duration(seconds: 30),
    this.maxDuration = const Duration(hours: 2),
    this.allowCrossOriginRedirects = false,
  }) : _newClient = clientFactory ?? http.Client.new;

  bool get canCancel => _transferring && !_abort.isCompleted;

  bool cancel() {
    if (!canCancel) return false;
    _abort.complete();
    _client?.close();
    return true;
  }

  void _checkTransfer() {
    if (_timedOut) {
      throw const DirectAudioImportException('The audio download timed out.');
    }
    if (_abort.isCompleted) {
      throw const DirectAudioImportException('Audio download cancelled.');
    }
  }

  static Uri _validate(Uri? uri) {
    if (uri == null ||
        uri.scheme != 'https' ||
        uri.host.isEmpty ||
        uri.authority.contains('@') ||
        uri.hasFragment ||
        uri.port < 1 ||
        uri.port > 65535) {
      throw const DirectAudioImportException(
        'Enter a direct HTTPS audio link without embedded credentials or a fragment.',
      );
    }
    return uri;
  }

  Future<String> importUrl(
    String url, {
    String? title,
    void Function(int received, int? total)? onProgress,
    void Function()? onImporting,
  }) => _run(url, onProgress, (audio) async {
    onImporting?.call();
    final name = title?.trim();
    final id = await library.importFiles([
      audio.path,
    ], title: name == null || name.isEmpty ? null : name);
    if (id == null) {
      throw const DirectAudioImportException(
        'The audio file could not be imported.',
      );
    }
    return id;
  });

  /// Downloads one audio file into [destination] as `<baseName><ext>`
  /// without importing it, so several files can become one book.
  Future<File> downloadTo(
    String url,
    Directory destination,
    String baseName, {
    void Function(int received, int? total)? onProgress,
  }) => _run(
    url,
    onProgress,
    (audio) => audio.rename(
      p.join(destination.path, '$baseName${p.extension(audio.path)}'),
    ),
  );

  Future<T> _run<T>(
    String url,
    void Function(int received, int? total)? onProgress,
    Future<T> Function(File audio) finish,
  ) async {
    if (_started) throw StateError('This audio import has already started.');
    _started = true;
    _transferring = true;
    Directory? stage;
    final deadline = Timer(maxDuration, () {
      if (canCancel) {
        _timedOut = true;
        cancel();
      }
    });
    try {
      final uri = _validate(Uri.tryParse(url.trim()));
      stage = await (temporaryDirectory ?? Directory.systemTemp).createTemp(
        'crisper-audio-',
      );
      final (response, finalUri) = await _open(uri);
      final audio = await _download(response, finalUri, stage, onProgress);
      _checkTransfer();
      _transferring = false;
      _client?.close();
      return await finish(audio);
    } on DirectAudioImportException {
      rethrow;
    } on TimeoutException {
      _checkTransfer();
      throw const DirectAudioImportException('The audio download timed out.');
    } on Exception {
      // Network and platform exceptions can contain the complete signed URL.
      _checkTransfer();
      throw DirectAudioImportException(
        _transferring
            ? 'Could not download the audio file. Check the link, connection and free space.'
            : 'Could not import the downloaded audio. Check available storage.',
      );
    } finally {
      _transferring = false;
      deadline.cancel();
      _client?.close();
      _client = null;
      // Release request/response listeners, including signed URL references,
      // when the UI keeps the completed job to display its result.
      if (!_abort.isCompleted) _abort.complete();
      if (stage != null) await stage.delete(recursive: true);
    }
  }

  Future<(http.StreamedResponse, Uri)> _open(Uri uri) async {
    for (var hops = 0; hops <= 5; hops++) {
      _checkTransfer();
      final client = _client = _newClient();
      final request =
          http.AbortableRequest('GET', uri, abortTrigger: _abort.future)
            ..followRedirects = false
            ..headers['Accept-Encoding'] = 'identity';
      final response = await Future.any<http.StreamedResponse>([
        client.send(request).timeout(timeout),
        // Name resolution can still be outstanding when a socket is aborted.
        _abort.future.then<http.StreamedResponse>((_) {
          _checkTransfer();
          throw const DirectAudioImportException('Audio download closed.');
        }),
      ]);
      _checkTransfer();
      if (const {301, 302, 303, 307, 308}.contains(response.statusCode)) {
        final location = response.headers['location'];
        if (hops == 5 || location == null || location.isEmpty) {
          throw const DirectAudioImportException(
            'The audio redirect could not be followed.',
          );
        }
        final next = _validate(uri.resolve(location));
        if (!allowCrossOriginRedirects && uri.origin != next.origin) {
          throw const DirectAudioImportException(
            'The link redirects to a different server. Enter the final HTTPS audio link.',
          );
        }
        client.close();
        uri = next;
        continue;
      }
      return (response, uri);
    }
    throw const DirectAudioImportException(
      'The audio redirect limit was exceeded.',
    );
  }

  Future<File> _download(
    http.StreamedResponse response,
    Uri uri,
    Directory stage,
    void Function(int received, int? total)? onProgress,
  ) async {
    if (response.statusCode != HttpStatus.ok) {
      throw DirectAudioImportException(
        'The audio server returned HTTP ${response.statusCode}.',
      );
    }
    final type = (response.headers['content-type'] ?? '')
        .split(';')
        .first
        .trim()
        .toLowerCase();
    if (type.contains('html') ||
        response.headers.containsKey('icy-metaint') ||
        response.headers.containsKey('content-range') ||
        (response.headers['content-encoding'] ?? 'identity').toLowerCase() !=
            'identity') {
      throw const DirectAudioImportException(
        'This link does not serve a complete audio file.',
      );
    }
    final total = response.contentLength;
    if (total == 0) {
      throw const DirectAudioImportException('The audio file is empty.');
    }
    if (total != null && total > maxBytes) {
      throw const DirectAudioImportException(
        'The audio file exceeds the download limit.',
      );
    }
    final part = File(p.join(stage.path, 'download.part'));
    final output = await part.open(mode: FileMode.write);
    final prefix = <int>[];
    String? extension;
    var received = 0;
    try {
      onProgress?.call(0, total);
      await for (final chunk in response.stream.timeout(timeout)) {
        _checkTransfer();
        received += chunk.length;
        if (received > maxBytes) {
          throw const DirectAudioImportException(
            'The audio file exceeds the download limit.',
          );
        }
        if (total != null && received > total) {
          throw const DirectAudioImportException(
            'The audio file size changed.',
          );
        }
        if (prefix.length < 16) {
          prefix.addAll(chunk.take(16 - prefix.length));
          if (prefix.length == 16) extension = _audioExtension(prefix, uri);
        }
        await output.writeFrom(chunk);
        onProgress?.call(received, total);
      }
    } finally {
      await output.close();
    }
    _checkTransfer();
    if (total != null && received != total) {
      throw const DirectAudioImportException(
        'The audio download was incomplete.',
      );
    }
    extension ??= _audioExtension(prefix, uri);
    return part.rename(p.join(stage.path, 'Audio download$extension'));
  }

  static String _audioExtension(List<int> bytes, Uri uri) {
    final extension = _recognizeContainer(bytes, uri);
    if (extension == null) {
      throw const DirectAudioImportException(
        'The link did not return a recognized audio file.',
      );
    }
    return extension;
  }

  // Use the container signature as the acceptance check. A suggested filename
  // may refine a shared container (.m4b/.m4a, .opus/.ogg), never the disk path.
  static String? _recognizeContainer(List<int> bytes, Uri uri) {
    if (bytes.length < 12) return null;
    final head = String.fromCharCodes(bytes);
    final hint = uri.pathSegments.isEmpty
        ? ''
        : p.posix.extension(uri.pathSegments.last).toLowerCase();
    String choose(String fallback, List<String> compatible) =>
        audioExtensions.contains(hint) && compatible.contains(hint)
        ? hint
        : fallback;
    final tag = head.substring(0, 4);
    if (const {'RIFF', 'RF64', 'RIFX'}.contains(tag) &&
        head.substring(8, 12) == 'WAVE') {
      return '.wav';
    }
    if (tag == 'FORM' &&
        const {'AIFF', 'AIFC'}.contains(head.substring(8, 12))) {
      return choose('.aiff', ['.aif']);
    }
    if (tag == 'fLaC') return '.flac';
    if (tag == 'OggS') return choose('.ogg', ['.opus']);
    if (head.substring(4, 8) == 'ftyp') {
      return choose('.m4a', ['.m4b', '.mov', '.3gp']);
    }
    if (bytes[0] == 0x1a &&
        bytes[1] == 0x45 &&
        bytes[2] == 0xdf &&
        bytes[3] == 0xa3) {
      return choose('.mka', ['.webm', '.mkv']);
    }
    if (head.startsWith(
      String.fromCharCodes([0x30, 0x26, 0xb2, 0x75, 0x8e, 0x66, 0xcf, 0x11]),
    )) {
      return '.wma';
    }
    if (head.startsWith('ID3')) return choose('.mp3', ['.mp2', '.aac']);
    if (bytes[0] == 0xff && (bytes[1] & 0xf6) == 0xf0) return '.aac';
    if (bytes[0] == 0xff &&
        (bytes[1] & 0xe0) == 0xe0 &&
        (bytes[1] & 0x18) != 0x08 &&
        (bytes[1] & 0x06) != 0 &&
        (bytes[2] >> 4) != 0x0f &&
        (bytes[2] & 0x0c) != 0x0c) {
      return choose('.mp3', ['.mp2']);
    }
    return null;
  }
}
