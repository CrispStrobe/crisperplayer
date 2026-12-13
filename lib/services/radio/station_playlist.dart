import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

/// One playable entry from a station link or playlist file.
class StationEntry {
  final Uri url;
  final String? title;

  /// What the stream itself announced (Content-Type, icy-br), when known.
  final String codec;
  final int bitrate;
  final bool hls;
  const StationEntry(
    this.url, [
    this.title,
    this.codec = '',
    this.bitrate = 0,
    this.hls = false,
  ]);

  /// The format name for an audio Content-Type, or empty.
  static String codecFor(String contentType) => switch (contentType) {
    'audio/mpeg' || 'audio/mp3' || 'audio/mpeg3' => 'MP3',
    'audio/aac' || 'audio/aacp' || 'audio/x-aac' || 'audio/mp4' => 'AAC',
    'audio/ogg' || 'application/ogg' || 'audio/vorbis' => 'OGG',
    'audio/opus' => 'OPUS',
    'audio/flac' || 'audio/x-flac' => 'FLAC',
    _ => '',
  };
}

/// Why a station link could not be used. The message is shown to the listener.
class StationLinkException implements Exception {
  final String message;
  const StationLinkException(this.message);
  @override
  String toString() => message;
}

/// Parses user-supplied station links and single-station M3U/PLS playlists.
///
/// HLS playlists (`#EXT-X-` tags) are media playlists rather than station
/// lists: the player opens them directly, so they are returned unchanged.
abstract final class StationPlaylist {
  /// Playlists are small text files; anything larger is not a station list.
  static const maxPlaylistBytes = 64 * 1024;

  /// Validates a stream locator. Only HTTP(S) is played; credentials embedded
  /// in the URL are rejected so they never reach the library or a backup.
  static Uri parseStreamUrl(String input) {
    final text = input.trim();
    final uri = Uri.tryParse(text);
    if (text.isEmpty || uri == null || !uri.hasScheme) {
      throw const StationLinkException('Enter a full http:// or https:// link');
    }
    if (uri.scheme != 'http' && uri.scheme != 'https') {
      throw const StationLinkException(
        'Only http:// and https:// station links are supported',
      );
    }
    if (uri.host.isEmpty) {
      throw const StationLinkException('The station link has no host');
    }
    if (uri.userInfo.isNotEmpty) {
      throw const StationLinkException(
        'Links containing a user name or password are not supported',
      );
    }
    return uri.removeFragment();
  }

  static bool isHls(String text) => text.contains('#EXT-X-');

  /// Recognizes playlist text by content, independent of the file name.
  static bool looksLikePlaylist(String text) {
    final start = text.trimLeft();
    return start.startsWith('#EXTM3U') ||
        start.toLowerCase().startsWith('[playlist]') ||
        _lines(text).any((line) => !line.startsWith('#') && _isHttp(line));
  }

  /// Returns the HTTP(S) entries of an M3U or PLS playlist in file order.
  /// Relative entries resolve against [base] when it is known.
  static List<StationEntry> parse(String text, {Uri? base}) {
    final lines = _lines(text);
    if (lines.isNotEmpty && lines.first.toLowerCase() == '[playlist]') {
      return _parsePls(lines, base);
    }
    return _parseM3u(lines, base);
  }

  static List<StationEntry> _parseM3u(List<String> lines, Uri? base) {
    final entries = <StationEntry>[];
    String? title;
    for (final line in lines) {
      if (line.startsWith('#EXTINF')) {
        final comma = line.indexOf(',');
        final value = comma < 0 ? '' : line.substring(comma + 1).trim();
        title = value.isEmpty ? null : value;
        continue;
      }
      if (line.startsWith('#')) continue;
      final url = _resolve(line, base);
      if (url != null) entries.add(StationEntry(url, title));
      title = null;
    }
    return entries;
  }

  static List<StationEntry> _parsePls(List<String> lines, Uri? base) {
    final files = <int, String>{};
    final titles = <int, String>{};
    final pattern = RegExp(
      r'^(file|title)(\d+)\s*=\s*(.*)$',
      caseSensitive: false,
    );
    for (final line in lines) {
      final match = pattern.firstMatch(line);
      if (match == null) continue;
      final index = int.parse(match.group(2)!);
      final value = match.group(3)!.trim();
      if (value.isEmpty) continue;
      if (match.group(1)!.toLowerCase() == 'file') {
        files[index] = value;
      } else {
        titles[index] = value;
      }
    }
    final indexes = files.keys.toList()..sort();
    return [
      for (final index in indexes)
        if (_resolve(files[index]!, base) case final url?)
          StationEntry(url, titles[index]),
    ];
  }

  static Uri? _resolve(String value, Uri? base) {
    final parsed = Uri.tryParse(value.trim());
    if (parsed == null) return null;
    final url = parsed.hasScheme ? parsed : base?.resolveUri(parsed);
    if (url == null || (url.scheme != 'http' && url.scheme != 'https')) {
      return null;
    }
    if (url.host.isEmpty || url.userInfo.isNotEmpty) return null;
    return url;
  }

  static bool _isHttp(String line) {
    final lower = line.toLowerCase();
    return lower.startsWith('http://') || lower.startsWith('https://');
  }

  static List<String> _lines(String text) => const LineSplitter()
      .convert(text.startsWith('﻿') ? text.substring(1) : text)
      .map((line) => line.trim())
      .where((line) => line.isNotEmpty)
      .toList();

  static const _playlistTypes = {
    'audio/x-mpegurl',
    'audio/mpegurl',
    'application/x-mpegurl',
    'application/vnd.apple.mpegurl',
    'audio/x-scpls',
    'audio/scpls',
    'application/pls+xml',
  };

  static bool _hasPlaylistExtension(Uri url) {
    final path = url.path.toLowerCase();
    return path.endsWith('.m3u') ||
        path.endsWith('.m3u8') ||
        path.endsWith('.pls');
  }

  /// Turns a link into a playable stream. A playlist link is downloaded
  /// (bounded) and its first entry chosen; an audio link is returned as is
  /// without reading the stream body.
  static Future<StationEntry> resolve(
    Uri url, {
    http.Client? client,
    Duration timeout = const Duration(seconds: 15),
  }) async {
    final owned = client == null;
    final http.Client c = client ?? http.Client();
    try {
      final request = http.Request('GET', url)
        ..followRedirects = true
        ..maxRedirects = 5;
      final response = await c.send(request).timeout(timeout);
      final type = (response.headers['content-type'] ?? '')
          .split(';')
          .first
          .trim()
          .toLowerCase();
      final playlistByType = _playlistTypes.contains(type);
      final textual = type.startsWith('text/') || type.isEmpty;
      if (!playlistByType && !(textual && _hasPlaylistExtension(url))) {
        // An audio stream never ends; do not read its body here.
        unawaited(response.stream.listen(null).cancel());
        if (response.statusCode >= 400) {
          throw StationLinkException(
            'The station answered with HTTP ${response.statusCode}',
          );
        }
        final bitrate = RegExp(
          r'^\d+',
        ).firstMatch(response.headers['icy-br'] ?? '')?.group(0);
        return StationEntry(
          url,
          null,
          StationEntry.codecFor(type),
          int.tryParse(bitrate ?? '') ?? 0,
        );
      }
      if (response.statusCode >= 400) {
        unawaited(response.stream.listen(null).cancel());
        throw StationLinkException(
          'The playlist answered with HTTP ${response.statusCode}',
        );
      }
      final bytes = <int>[];
      await for (final chunk in response.stream.timeout(timeout)) {
        bytes.addAll(chunk);
        if (bytes.length > maxPlaylistBytes) {
          throw const StationLinkException('The playlist is too large');
        }
      }
      final text = utf8.decode(bytes, allowMalformed: true);
      if (isHls(text)) return StationEntry(url, null, '', 0, true);
      final entries = parse(text, base: url);
      if (entries.isEmpty) {
        throw const StationLinkException(
          'The playlist contains no http:// or https:// stream',
        );
      }
      return entries.first;
    } on TimeoutException {
      throw const StationLinkException('The station did not answer in time');
    } on http.ClientException catch (error) {
      throw StationLinkException(
        'Could not reach the station: ${error.message}',
      );
    } finally {
      if (owned) c.close();
    }
  }
}
