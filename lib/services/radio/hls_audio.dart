import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:pointycastle/export.dart';

import 'hls_demux.dart';
import 'hls_playlist.dart';

/// Some live audio, and the title it belongs to.
typedef LiveAudio = ({Uint8List audio, String? title});

/// An HLS radio station as one continuous MP3 or ADTS stream, for players
/// that know neither playlists nor segments (the Windows/Linux decoder).
///
/// [open] follows the playlists to the best audio; [audio] then loads segment
/// after segment for as long as someone listens. Reading slowly or pausing is
/// fine: a listener who falls behind the playlist rejoins near its live end.
final class HlsAudio {
  HlsAudio._(this._client, this._address, this._playlist);

  static const _playlistLimit = 4 << 20, _segmentLimit = 64 << 20;

  /// Segments before the live end at which playback starts (RFC 8216, 6.3.3).
  static const _lead = 3;

  final HttpClient _client;
  final Uri _address;
  HlsPlaylist _playlist;

  /// How long the stream can be silent while all is well.
  Duration get patience =>
      Duration(seconds: (_playlist.target * 3 + 10).clamp(20, 90));

  /// Pauses between playlist requests; shorter in tests.
  static Duration Function(double seconds) pause = (seconds) =>
      Duration(milliseconds: (seconds * 1000).round());

  /// [text] is the playlist already received from [address].
  static Future<HlsAudio> open(
    HttpClient client,
    Uri address,
    String text,
  ) async {
    var playlist = HlsPlaylist.parse(text, address);
    if (playlist.variants.isEmpty) {
      return HlsAudio._(client, address, playlist);
    }
    Object failure = const FormatException('The HLS playlist is empty');
    for (final variant in playlist.variants.take(4)) {
      try {
        final (from, data) = await _get(client, variant, _playlistLimit);
        playlist = HlsPlaylist.parse(
          utf8.decode(data, allowMalformed: true),
          from,
        );
        if (playlist.variants.isEmpty) {
          return HlsAudio._(client, from, playlist);
        }
      } catch (error) {
        failure = error;
      }
    }
    throw failure;
  }

  /// The audio, with the title from where it applies. Ends when the station
  /// does, or when nothing new could be loaded for [patience].
  Stream<LiveAudio> audio() async* {
    final demuxer = HlsDemuxer();
    final keys = <Uri, Uint8List>{};
    HlsMap? map;
    String? title;
    int? next;
    var unusable = 0;
    final stalled = Stopwatch()..start();
    while (true) {
      final segments = _playlist.segments;
      var played = false;
      if (segments.isNotEmpty) {
        final first = segments.first.sequence, last = segments.last.sequence;
        // Start, fell behind, or the station began to count anew.
        if (next == null || next < first || next > last + 1) {
          next = _playlist.ended || segments.length <= _lead
              ? first
              : last + 1 - _lead;
        }
        for (final segment in segments) {
          if (segment.sequence < next!) continue;
          next = segment.sequence + 1;
          final HlsAudioData data;
          try {
            if (segment.map != null && segment.map != map) {
              final HlsMap(:uri, :range) = segment.map!;
              demuxer.initialize(
                await _load(_client, uri, range, _segmentLimit),
              );
              map = segment.map;
            }
            data = demuxer.demux(await _segment(segment, keys));
            unusable = 0;
          } on FormatException {
            if (++unusable >= _lead) rethrow;
            continue;
          } catch (_) {
            continue; // One lost segment is a gap, not the end.
          }
          title = segment.title ?? data.title ?? title;
          if (data.audio.isEmpty) continue;
          played = true;
          stalled.reset();
          yield (audio: data.audio, title: title);
        }
      }
      if (_playlist.ended || stalled.elapsed > patience) return;
      final target = _playlist.target.clamp(1, 30);
      await Future<void>.delayed(pause(played ? target * 0.8 : target / 2));
      try {
        final (_, data) = await _get(_client, _address, _playlistLimit);
        _playlist = HlsPlaylist.parse(
          utf8.decode(data, allowMalformed: true),
          _address,
        );
      } catch (_) {
        // Tried again until [patience] runs out.
      }
    }
  }

  Future<Uint8List> _segment(HlsSegment s, Map<Uri, Uint8List> keys) async {
    final data = await _load(_client, s.uri, s.range, _segmentLimit);
    final key = s.key;
    if (key == null) return data;
    final uri = key.uri;
    if (key.method != 'AES-128' || uri == null) {
      throw FormatException('This station is encrypted (${key.method})');
    }
    final secret = keys[uri] ??= await _load(_client, uri, null, 1024);
    if (secret.length != 16 || data.isEmpty || data.length % 16 != 0) {
      throw const FormatException('The HLS decryption key does not fit');
    }
    final iv = Uint8List(16);
    final hex = (key.iv ?? s.sequence.toRadixString(16)).padLeft(32, '0');
    for (var i = 0; i < 16; i++) {
      iv[i] = int.parse(hex.substring(i * 2, i * 2 + 2), radix: 16);
    }
    final cipher = CBCBlockCipher(AESEngine())
      ..init(false, ParametersWithIV(KeyParameter(secret), iv));
    final plain = Uint8List(data.length);
    for (var at = 0; at < data.length; at += 16) {
      cipher.processBlock(data, at, plain, at);
    }
    final padding = plain.last;
    return padding < 1 || padding > 16
        ? plain
        : Uint8List.sublistView(plain, 0, plain.length - padding);
  }

  static Future<Uint8List> _load(
    HttpClient client,
    Uri uri,
    HlsRange? range,
    int limit,
  ) async => (await _get(client, uri, limit, range)).$2;

  /// The body and the address it finally came from.
  static Future<(Uri, Uint8List)> _get(
    HttpClient client,
    Uri uri,
    int limit, [
    HlsRange? range,
  ]) => () async {
    for (var hops = 0; hops < 6; hops++) {
      if (uri.scheme != 'http' && uri.scheme != 'https') {
        throw HttpException('Unsupported address', uri: uri);
      }
      final request = await client.getUrl(uri);
      request.followRedirects = false;
      // Playlists of stations with hours of replay are long, and reloaded
      // every few seconds.
      final playlist = limit == _playlistLimit;
      request.headers.set(
        HttpHeaders.acceptEncodingHeader,
        playlist ? 'gzip' : 'identity',
      );
      if (range != null) {
        request.headers.set(
          HttpHeaders.rangeHeader,
          'bytes=${range.start}-${range.start + range.length - 1}',
        );
      }
      final response = await request.close();
      final location = response.headers.value(HttpHeaders.locationHeader);
      if (response.isRedirect && location != null) {
        await response.drain<void>();
        uri = uri.resolve(location);
        continue;
      }
      final ok = response.statusCode == 200 || response.statusCode == 206;
      if (!ok) {
        await response.drain<void>();
        throw HttpException('HTTP ${response.statusCode}', uri: uri);
      }
      final body = BytesBuilder(copy: false);
      await for (final part in response) {
        body.add(part);
        if (body.length > limit) {
          throw HttpException('Oversized HLS response', uri: uri);
        }
      }
      var data = body.takeBytes();
      if (playlist && data.length > 2 && data[0] == 0x1f && data[1] == 0x8b) {
        data = Uint8List.fromList(gzip.decode(data));
      }
      if (range != null && response.statusCode == 200) {
        // The server ignored the range.
        final end = range.start + range.length;
        if (end > data.length) throw HttpException('Short file', uri: uri);
        data = Uint8List.sublistView(data, range.start, end);
      }
      return (uri, data);
    }
    throw HttpException('Too many redirects', uri: uri);
  }().timeout(const Duration(seconds: 20));
}

/// Interleaves titles the way ICY radio servers do: after every [interval]
/// audio bytes a length byte and, when it changed, `StreamTitle='…';`.
Stream<Uint8List> withIcyTitles(Stream<LiveAudio> source, int interval) async* {
  var left = interval;
  String? sent;
  await for (final (:audio, :title) in source) {
    final out = BytesBuilder(copy: false);
    var at = 0;
    while (at < audio.length) {
      final take = left < audio.length - at ? left : audio.length - at;
      out.add(Uint8List.sublistView(audio, at, at + take));
      at += take;
      left -= take;
      if (left > 0) continue;
      left = interval;
      if (title == sent) {
        out.addByte(0);
        continue;
      }
      sent = title;
      final text = utf8.encode(
        "StreamTitle='${(title ?? '').replaceAll("';", "'")}';",
      );
      // At most 255 blocks of 16 bytes: an absurd title is dropped.
      final block = Uint8List(
        text.length > 4080 ? 0 : (text.length + 15) ~/ 16 * 16,
      );
      if (block.isNotEmpty) block.setAll(0, text);
      out
        ..addByte(block.length ~/ 16)
        ..add(block);
    }
    yield out.takeBytes();
  }
}
