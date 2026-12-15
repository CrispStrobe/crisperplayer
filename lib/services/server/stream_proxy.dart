import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import '../radio/hls_audio.dart';
import '../radio/live_recording.dart';

/// A loopback-only HTTP relay for streaming from servers that authenticate
/// with a header (WebDAV, Nextcloud, Plex), so no credential ever goes into a
/// player URL.
///
/// [register] returns `http://127.0.0.1:<port>/<random>/<name>`; only that
/// exact unguessable path is served, only with GET or HEAD, and only for a
/// limited time. Each request is relayed to the registered target with its
/// headers plus the player's Range/If-Range, and the status, length, range
/// and type headers come back. A target with headers is followed only within
/// its origin: credentials are never sent to another server.
class StreamProxy {
  StreamProxy._();
  static final instance = StreamProxy._();

  static const lifetime = Duration(hours: 12);

  /// A server that sends nothing for this long ends the relayed response,
  /// so a player reading synchronously (the desktop decoder) sees the
  /// connection close and asks again instead of waiting forever.
  Duration idleTimeout = const Duration(seconds: 20);
  static const maxEntries = 256;

  HttpServer? _server;
  Future<HttpServer>? _starting;
  final _client = HttpClient()
    ..connectionTimeout = const Duration(seconds: 15)
    ..autoUncompress = false;
  final _entries =
      <
        String,
        ({
          Uri target,
          Map<String, String> headers,
          bool live,
          bool hls,
          LiveRecording? recording,
          Duration at,
          String type,
          DateTime until,
        })
      >{};

  /// Where a target's redirects led, so the many range requests of one
  /// recording do not each repeat them. Dropped when it stops working.
  final _resolved = <String, Uri>{};
  final _random = Random.secure();

  /// iOS can take the listening socket from an app that slept in the
  /// background, without a word; then a new one is needed.
  Future<HttpServer> _running() async {
    final starting = _starting;
    if (starting != null) {
      final server = await starting;
      try {
        (await Socket.connect(
          InternetAddress.loopbackIPv4,
          server.port,
          timeout: const Duration(seconds: 1),
        )).destroy();
        return server;
      } on IOException catch (error) {
        // Too busy to answer in time: no reason to drop its other listeners.
        if (error is SocketException && error.osError == null) return server;
        if (identical(_starting, starting)) _starting = null;
        server.close(force: true).ignore();
      }
    }
    return _start();
  }

  Future<HttpServer> _start() => _starting ??= () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((r) => _handle(r).catchError((Object _) {}));
    return _server = server;
  }();

  String _secret() => List.generate(
    16,
    (_) => _random.nextInt(256).toRadixString(16).padLeft(2, '0'),
  ).join();

  /// A local URL that relays to [target] with [headers].
  ///
  /// With [live], an HLS playlist is played rather than relayed: the answer is
  /// the station's audio as one endless stream ([HlsAudio]). [hls] says that it
  /// is one even if neither its address nor its type shows it.
  Future<Uri> register(
    Uri target,
    Map<String, String> headers, {
    String name = 'audio',
    bool live = false,
    bool hls = false,
  }) async {
    if (target.scheme != 'https' && target.scheme != 'http') {
      throw const FormatException('Only HTTP(S) sources can be streamed.');
    }
    return _publish(
      name,
      (until) => (
        target: target,
        headers: headers,
        live: live || hls,
        hls: hls,
        recording: null,
        at: Duration.zero,
        type: '',
        until: until,
      ),
    );
  }

  /// A local URL that plays [recording] from [at] on, and then the broadcast.
  /// System players believe the [type].
  Future<Uri> registerRecording(
    LiveRecording recording,
    Duration at, {
    String type = 'audio/aac',
  }) => _publish(
    'live',
    (until) => (
      target: Uri(),
      headers: const {},
      live: true,
      hls: false,
      recording: recording,
      at: at,
      type: type,
      until: until,
    ),
  );

  Future<Uri> _publish(
    String name,
    ({
      Uri target,
      Map<String, String> headers,
      bool live,
      bool hls,
      LiveRecording? recording,
      Duration at,
      String type,
      DateTime until,
    })
    Function(DateTime until)
    entry,
  ) async {
    final server = await _running();
    final now = DateTime.now();
    _entries.removeWhere((_, e) => e.until.isBefore(now));
    while (_entries.length >= maxEntries) {
      _entries.remove(_entries.keys.first);
    }
    _resolved.removeWhere((key, _) => !_entries.containsKey(key));
    final key = _secret();
    _entries[key] = entry(now.add(lifetime));
    final safe = name.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
    return Uri(
      scheme: 'http',
      host: '127.0.0.1',
      port: server.port,
      pathSegments: [key, safe.isEmpty ? 'audio' : safe],
    );
  }

  Future<void> _handle(HttpRequest request) async {
    final response = request.response;
    final segments = request.uri.pathSegments;
    final entry = segments.isEmpty ? null : _entries[segments.first];
    if (entry == null ||
        entry.until.isBefore(DateTime.now()) ||
        !{'GET', 'HEAD'}.contains(request.method)) {
      response.statusCode = HttpStatus.notFound;
      await response.close();
      return;
    }
    if (entry.recording case final recording?) {
      await _sendLive(
        request,
        recording.listen(entry.at),
        recording.patience,
        type: entry.type,
      );
      return;
    }
    final key = segments.first;
    var resolved = _resolved[key];
    var target = resolved ?? entry.target;
    HttpClientResponse? upstream;
    try {
      for (var hops = 0; ; hops++) {
        final HttpClientRequest outgoing;
        try {
          outgoing = await _client.openUrl(request.method, target);
        } catch (_) {
          if (resolved == null) rethrow;
          resolved = null;
          _resolved.remove(key);
          target = entry.target;
          continue;
        }
        outgoing.followRedirects = false;
        outgoing.headers.set(HttpHeaders.acceptEncodingHeader, 'identity');
        entry.headers.forEach(outgoing.headers.set);
        for (final name in [
          HttpHeaders.rangeHeader,
          HttpHeaders.ifRangeHeader,
          // Radio: the station interleaves titles only when asked to.
          'icy-metadata',
        ]) {
          final value = request.headers.value(name);
          if (value != null) outgoing.headers.set(name, value);
        }
        final answer = await outgoing.close();
        if (!answer.isRedirect) {
          if (resolved != null && answer.statusCode >= 400) {
            // A temporary address expired: ask the original again.
            await answer.drain<void>();
            resolved = null;
            _resolved.remove(key);
            target = entry.target;
            continue;
          }
          if (target != entry.target && answer.statusCode < 300) {
            _resolved[key] = target;
          }
          upstream = answer;
          break;
        }
        final location = answer.headers.value(HttpHeaders.locationHeader);
        await answer.drain<void>();
        final next = location == null ? null : target.resolve(location);
        final sameOrigin =
            next != null &&
            next.scheme == entry.target.scheme &&
            next.host == entry.target.host &&
            next.port == entry.target.port;
        final anonymousWeb =
            entry.headers.isEmpty &&
            next != null &&
            (next.scheme == 'http' || next.scheme == 'https');
        if (next == null || hops >= 4 || !(sameOrigin || anonymousWeb)) {
          // Never carry credentials to another origin. Without any (radio
          // stations usually redirect to a broadcast server), follow.
          response.statusCode = HttpStatus.badGateway;
          await response.close();
          return;
        }
        target = next;
      }
    } catch (_) {
      response.statusCode = HttpStatus.badGateway;
      await response.close();
      return;
    }
    if (entry.live &&
        request.method == 'GET' &&
        upstream.statusCode == HttpStatus.ok &&
        (entry.hls ||
            target.path.toLowerCase().contains('.m3u8') ||
            (upstream.headers.value(HttpHeaders.contentTypeHeader) ?? '')
                .toLowerCase()
                .contains('mpegurl'))) {
      await _hls(request, target, upstream);
      return;
    }
    response.statusCode = upstream.statusCode;
    for (final name in [
      HttpHeaders.contentTypeHeader,
      HttpHeaders.contentLengthHeader,
      HttpHeaders.contentRangeHeader,
      HttpHeaders.acceptRangesHeader,
      HttpHeaders.etagHeader,
      HttpHeaders.lastModifiedHeader,
      // Without it the player could not separate titles from audio.
      'icy-metaint',
    ]) {
      final value = upstream.headers.value(name);
      if (value != null) response.headers.set(name, value);
    }
    if (upstream.statusCode == HttpStatus.unauthorized ||
        upstream.statusCode == HttpStatus.forbidden) {
      // The player only learns that access failed, never a server page.
      await upstream.drain<void>();
      response.headers.contentLength = 0;
      await response.close();
      return;
    }
    try {
      await response.addStream(upstream.timeout(idleTimeout));
      await response.close();
    } catch (_) {
      // Stalled or broken upstream: the shortened response closes the
      // connection, and the player resumes with a new range request.
      try {
        await response.close();
      } catch (_) {}
    }
  }

  static const _titleInterval = 8192;

  /// Answers with the audio of the HLS station whose playlist is [upstream].
  Future<void> _hls(
    HttpRequest request,
    Uri target,
    HttpClientResponse upstream,
  ) async {
    final response = request.response;
    final HlsAudio station;
    try {
      final body = BytesBuilder(copy: false);
      await for (final part in upstream.timeout(idleTimeout)) {
        body.add(part);
        if (body.length > 4 << 20) throw const FormatException('Too long');
      }
      station = await HlsAudio.open(
        _client,
        target,
        utf8.decode(body.takeBytes(), allowMalformed: true),
      );
    } catch (_) {
      response.statusCode = HttpStatus.badGateway;
      await response.close();
      return;
    }
    await _sendLive(request, station.audio(), station.patience);
  }

  Future<void> _sendLive(
    HttpRequest request,
    Stream<LiveAudio> audio,
    Duration patience, {
    String type = 'audio/aac',
  }) async {
    final response = request.response;
    final titles = request.headers.value('icy-metadata') == '1';
    response.bufferOutput = false;
    response.headers
      ..set(HttpHeaders.contentTypeHeader, type)
      // HLS segments arrive in bursts; see LiveHttpStream.idleLimit.
      ..set('x-live-patience', '${patience.inSeconds}');
    if (titles) response.headers.set('icy-metaint', '$_titleInterval');
    try {
      // The listener learns the patience before the first segment arrives.
      await response.flush();
      await response.addStream(
        titles
            ? withIcyTitles(audio, _titleInterval)
            : audio.map((part) => part.audio),
      );
      await response.close();
    } catch (_) {
      // The listener left, or the station cannot be played further.
      try {
        await response.close();
      } catch (_) {}
    }
  }

  /// For tests: what iOS does to a sleeping app.
  Future<void> loseSocketForTesting() async => _server?.close(force: true);

  /// Stops serving; registered URLs stop working.
  Future<void> close() async {
    _entries.clear();
    _resolved.clear();
    await _server?.close(force: true);
    _server = null;
    _starting = null;
  }
}
