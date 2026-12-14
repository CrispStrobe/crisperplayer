// SPDX-License-Identifier: MIT
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'byte_source.dart' show NetworkSourceException;

/// An endless HTTP audio stream (internet radio) read without blocking.
///
/// [poll] takes what the socket already has: the worker never waits on a
/// quiet station, and pause or stop stay immediate. Chunked transfer coding
/// (the app's loopback relay uses it) and ICY metadata are removed; [title]
/// changes once the audio before it was taken. At most about [bufferLimit]
/// audio bytes are held; the rest waits in the socket.
///
/// A synchronous socket cannot tell a quiet peer from a closed one without
/// blocking, so a station silent for [idleLimit] counts as closed. A relay that
/// sends in bursts (HLS segments) asks for more with `X-Live-Patience`.
final class LiveHttpStream {
  LiveHttpStream(
    this.uri, {
    this.bufferLimit = 1024 * 1024,
    this.idleLimit = const Duration(seconds: 10),
    this.checkCancelled,
  }) {
    if (uri.scheme != 'http' || uri.host.isEmpty) {
      throw const FormatException(
        'Direct playback reads live streams through the local relay only',
      );
    }
    _socket = RawSynchronousSocket.connectSync(uri.host, uri.port);
    final target = uri.hasQuery ? '${uri.path}?${uri.query}' : uri.path;
    try {
      _socket.writeFromSync(
        latin1.encode(
          'GET ${target.isEmpty ? '/' : target} HTTP/1.1\r\n'
          'Host: ${uri.host}:${uri.port}\r\n'
          'Icy-MetaData: 1\r\n'
          'Accept-Encoding: identity\r\n'
          'Connection: close\r\n\r\n',
        ),
      );
      _readHead();
    } catch (_) {
      close();
      rethrow;
    }
  }

  final Uri uri;
  final int bufferLimit;
  Duration idleLimit;

  /// Polled while [wait]ing; throws to give up.
  final void Function()? checkCancelled;
  late final RawSynchronousSocket _socket;

  /// Audio bytes between ICY metadata blocks, or null without metadata.
  int? metaInterval;

  /// The `StreamTitle` belonging to the audio taken so far.
  String? title;

  // Titles ahead of the reader, by the audio byte they start at.
  final _pending = <(int, String?)>[];
  int _received = 0, _taken = 0;
  final _idle = Stopwatch();

  /// True once the station closed the connection or fell silent.
  bool closed = false;

  Uint8List _audio = Uint8List(64 * 1024);
  int _start = 0, _end = 0;

  // Bytes left of a finite body (a page or playlist, not a broadcast).
  int? _bodyLeft;

  // Chunked transfer state.
  bool _chunked = false;
  int _chunkLeft = 0; // data bytes left in the current chunk
  int _chunkState = 0; // 0 size line, 1 data, 2 CRLF after data, 3 trailer
  final _line = <int>[];

  // ICY state.
  int _audioLeft = 0, _metaLeft = -1;
  final _meta = BytesBuilder(copy: false);

  int get available => _end - _start;

  /// True when nothing more will arrive and every byte was taken.
  bool get ended => closed && available == 0;

  Uint8List peek(int count) =>
      Uint8List.sublistView(_audio, _start, _start + count);

  void skip(int count) {
    _start += count;
    _taken += count;
    _showTitles();
    if (_start == _end) _start = _end = 0;
  }

  void _showTitles() {
    while (_pending.isNotEmpty && _pending.first.$1 <= _taken) {
      title = _pending.removeAt(0).$2;
    }
  }

  /// Waits briefly for more data; for use while connecting only.
  void wait() {
    checkCancelled?.call();
    sleep(const Duration(milliseconds: 5));
  }

  /// Bytes ready in the socket; notes silence, and closes after too much.
  int _ready() {
    final n = _socket.available();
    if (n > 0) {
      _idle
        ..stop()
        ..reset();
    } else {
      _idle.start();
      if (_idle.elapsed >= idleLimit) closed = true;
    }
    return n;
  }

  void _readHead() {
    final head = <int>[];
    while (true) {
      if (_ready() <= 0) {
        if (closed) {
          throw const NetworkSourceException('The station does not answer');
        }
        wait();
        continue;
      }
      final got = _socket.readSync(1);
      if (got == null || got.isEmpty) {
        throw const NetworkSourceException('The station closed the connection');
      }
      head.add(got[0]);
      final n = head.length;
      if (n >= 4 &&
          head[n - 1] == 10 &&
          head[n - 2] == 13 &&
          head[n - 3] == 10 &&
          head[n - 4] == 13) {
        break;
      }
      if (n > 64 * 1024) {
        throw const NetworkSourceException('Oversized response headers');
      }
    }
    final lines = latin1.decode(head).split('\r\n');
    final status = int.tryParse(
      lines.first.split(' ').elementAtOrNull(1) ?? '',
    );
    if (status != 200) {
      throw NetworkSourceException(
        'The station refused the stream (${status == null ? 'no answer' : 'HTTP $status'})',
      );
    }
    for (final line in lines.skip(1)) {
      final i = line.indexOf(':');
      if (i <= 0) continue;
      final name = line.substring(0, i).trim().toLowerCase();
      final value = line.substring(i + 1).trim();
      if (name == 'icy-metaint') metaInterval = int.tryParse(value);
      if (name == 'x-live-patience') {
        final wanted = Duration(
          seconds: (int.tryParse(value) ?? 0).clamp(0, 120),
        );
        if (wanted > idleLimit) idleLimit = wanted;
      }
      if (name == 'content-length') _bodyLeft = int.tryParse(value);
      if (name == 'content-type' && value.toLowerCase().contains('mpegurl')) {
        throw const FormatException(
          'This station streams as HLS, which direct playback does not support',
        );
      }
      if (name == 'transfer-encoding' && value.contains('chunked')) {
        _chunked = true;
      }
    }
    final interval = metaInterval;
    if (interval != null && (interval <= 0 || interval > 1 << 20)) {
      metaInterval = null;
    }
    _audioLeft = metaInterval ?? 0;
  }

  /// Takes what has arrived, without waiting. Returns the bytes read.
  int poll() {
    if (closed || available >= bufferLimit) return 0;
    final n = _ready();
    if (n <= 0) return 0;
    final got = _socket.readSync(math.min(n, 64 * 1024));
    if (got == null || got.isEmpty) {
      closed = true;
      return 0;
    }
    if (_chunked) {
      _dechunk(got);
    } else {
      _deIcy(got, 0, got.length);
      final left = _bodyLeft;
      if (left != null && (_bodyLeft = left - got.length) <= 0) closed = true;
    }
    return got.length;
  }

  void _dechunk(List<int> data) {
    var i = 0;
    while (i < data.length && !closed) {
      switch (_chunkState) {
        case 0 || 3:
          final b = data[i++];
          if (b == 10) {
            final text = latin1.decode(_line).trim();
            _line.clear();
            if (_chunkState == 3) {
              if (text.isEmpty) closed = true;
              continue;
            }
            final size = int.tryParse(text.split(';').first, radix: 16);
            if (size == null) {
              throw const NetworkSourceException('Malformed chunked stream');
            }
            _chunkLeft = size;
            _chunkState = size == 0 ? 3 : 1;
          } else if (b != 13) {
            _line.add(b);
            if (_line.length > 1024) {
              throw const NetworkSourceException('Malformed chunked stream');
            }
          }
        case 1:
          final take = math.min(_chunkLeft, data.length - i);
          _deIcy(data, i, i + take);
          i += take;
          _chunkLeft -= take;
          if (_chunkLeft == 0) _chunkState = 2;
        case 2:
          // The CRLF after a chunk's data: two bytes, possibly split.
          final b = data[i++];
          if (b == 10) _chunkState = 0;
      }
    }
  }

  void _deIcy(List<int> data, int from, int to) {
    final interval = metaInterval;
    var i = from;
    while (i < to) {
      if (interval == null) {
        _append(data, i, to);
        return;
      }
      if (_metaLeft < 0 && _audioLeft > 0) {
        final take = math.min(_audioLeft, to - i);
        _append(data, i, i + take);
        _audioLeft -= take;
        i += take;
      } else if (_metaLeft < 0) {
        _metaLeft = data[i++] * 16;
        if (_metaLeft == 0) {
          _metaLeft = -1;
          _audioLeft = interval;
        }
      } else {
        final take = math.min(_metaLeft, to - i);
        _meta.add(data.sublist(i, i + take));
        _metaLeft -= take;
        i += take;
        if (_metaLeft == 0) {
          _title(_meta.takeBytes());
          _metaLeft = -1;
          _audioLeft = interval;
        }
      }
    }
  }

  void _title(Uint8List block) {
    var end = block.length;
    while (end > 0 && block[end - 1] == 0) {
      end--;
    }
    String text;
    try {
      text = utf8.decode(block.sublist(0, end));
    } on FormatException {
      text = latin1.decode(block.sublist(0, end));
    }
    final m = RegExp(r"StreamTitle='(.*?)';", dotAll: true).firstMatch(text);
    if (m == null) return;
    final next = m[1]!.trim();
    final value = next.isEmpty ? null : next;
    final latest = _pending.isEmpty ? title : _pending.last.$2;
    if (value != latest) {
      _pending.add((_received, value));
      _showTitles();
    }
  }

  void _append(List<int> data, int from, int to) {
    final n = to - from;
    if (_end + n > _audio.length) {
      if (_start > 0) {
        _audio.setRange(0, _end - _start, _audio, _start);
        _end -= _start;
        _start = 0;
      }
      if (_end + n > _audio.length) {
        final bigger = Uint8List(math.max(_audio.length * 2, _end + n));
        bigger.setRange(0, _end, _audio);
        _audio = bigger;
      }
    }
    _audio.setRange(_end, _end + n, data, from);
    _end += n;
    _received += n;
  }

  void close() {
    closed = true;
    try {
      _socket.closeSync();
    } on Object {
      // Already gone.
    }
  }
}
