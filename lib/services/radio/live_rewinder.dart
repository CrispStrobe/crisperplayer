import 'dart:io';

import '../server/stream_proxy.dart';
import 'live_recording.dart';

/// Opens stations as [LiveRecording]s and hands the player a loopback address
/// to hear them from: the part of live radio that every platform shares.
final class LiveRewinder {
  LiveRewinder({
    this.pauseLimit,
    this.byteLimit,
    this.formatLimit,
    this.keeps,
    Duration connectionTimeout = const Duration(seconds: 15),
  }) : _client = HttpClient()
         ..connectionTimeout = connectionTimeout
         ..autoUncompress = false;

  /// See [LiveRecording]; null means its own defaults.
  final Duration? pauseLimit;
  final int? byteLimit;

  /// For players that must be told the format: how long to wait for it. A
  /// station whose format cannot be kept is then refused by [open].
  final Duration? formatLimit;

  /// With [formatLimit]: the types the player may be given, by default all
  /// that can be kept (`audio/mpeg`, `audio/aac`, `audio/ogg`, `audio/flac`).
  final Set<String>? keeps;

  /// The message of the [FormatException] for a station that cannot be kept.
  static const refusal = 'This station cannot be kept';

  final HttpClient _client;
  Uri? _url;
  Duration _from = Duration.zero;
  int _openings = 0;

  /// What is kept of the current station.
  LiveRecording? recording;

  /// The position heard once the player has played for [played].
  Duration? heard(Duration played) => recording == null ? null : _from + played;

  /// A local address that plays [url] from [at] on if that is still kept, and
  /// otherwise the broadcast. Throws when the station cannot be opened.
  Future<Uri> open(Uri url, Duration? at, {bool hls = false}) async {
    var current = recording;
    final kept =
        current != null &&
        url == _url &&
        (at == null ? !current.done : current.keeps(at));
    if (!kept) {
      close();
      at = null;
      final opening = ++_openings;
      current = await LiveRecording.open(
        _client,
        url,
        hls: hls,
        pauseLimit: pauseLimit,
        byteLimit: byteLimit,
      );
      if (opening != _openings) {
        current.close();
        throw const LiveOpeningCancelled();
      }
      recording = current;
      _url = url;
    }
    var type = 'audio/aac';
    if (formatLimit case final limit?) {
      final opening = _openings;
      final known = await current.format.timeout(limit, onTimeout: () => null);
      if (opening != _openings) throw const LiveOpeningCancelled();
      if (known == null || !(keeps?.contains(known) ?? true)) {
        close();
        throw const FormatException(refusal);
      }
      type = known;
    }
    _from = current.positionFor(at ?? current.live);
    return StreamProxy.instance.registerRecording(current, _from, type: type);
  }

  /// Forgets the station, and gives up on one that is still being opened.
  void close() {
    _openings++;
    recording?.close();
    recording = null;
    _url = null;
  }

  void dispose() {
    close();
    _client.close(force: true);
  }
}

/// The station was closed while it was being opened.
final class LiveOpeningCancelled implements Exception {
  const LiveOpeningCancelled();
  @override
  String toString() => 'The station was closed while it was opened';
}
