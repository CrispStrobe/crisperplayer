// SPDX-License-Identifier: MIT
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

/// Synchronous random access to one recording's bytes, for the decoder in
/// the player's worker isolate.
abstract interface class ByteSource {
  /// Opens a local path, or an `http://` URL served with range requests.
  ///
  /// Network sources are meant for the app's loopback relay, which owns TLS,
  /// credentials and stall timeouts; `https` is refused here.
  static ByteSource open(
    String location, {
    void Function()? checkCancelled,
    int bufferLimit = HttpRangeSource.defaultBufferLimit,
  }) {
    final uri = Uri.tryParse(location);
    if (uri != null && uri.scheme == 'http') {
      return HttpRangeSource(
        uri,
        checkCancelled: checkCancelled,
        bufferLimit: bufferLimit,
      );
    }
    if (uri != null && uri.scheme == 'https') {
      throw const FormatException(
        'Direct playback reads https streams through the local relay only',
      );
    }
    return FileByteSource(File(location).openSync());
  }

  int get length;

  /// Whether reads go over the network (each miss is a request).
  bool get remote;

  /// Fills `buffer[start, start + count)` from [offset]; throws when the
  /// bytes cannot be read.
  void readInto(int offset, Uint8List buffer, int start, int count);

  void close();
}

final class FileByteSource implements ByteSource {
  FileByteSource(this.file) : length = file.lengthSync();
  final RandomAccessFile file;
  @override
  final int length;
  @override
  bool get remote => false;

  @override
  void readInto(int offset, Uint8List buffer, int start, int count) {
    file.setPositionSync(offset);
    var written = 0;
    while (written < count) {
      final got = file.readIntoSync(buffer, start + written, start + count);
      if (got == 0) throw const FormatException('Truncated audio payload');
      written += got;
    }
  }

  @override
  void close() => file.closeSync();
}

/// The network could not deliver the bytes, after retries.
class NetworkSourceException implements IOException {
  const NetworkSourceException(this.message);
  final String message;
  @override
  String toString() => message;
}

class _Retry implements Exception {
  const _Retry(this.reason);
  final String reason;
}

/// A seekable HTTP resource read through `Range` requests on one keep-alive
/// connection, with a bounded block cache.
///
/// At most [bufferLimit] bytes are held. A miss right after the last fetched
/// block reads ahead, doubling up to [readAhead] blocks in one request, so
/// sequential playback makes few requests; a miss elsewhere (a seek or a metadata probe) reads one. A dropped or short response is retried
/// on a new connection [retries] times with growing pauses before the read
/// fails with [NetworkSourceException].
final class HttpRangeSource implements ByteSource {
  static const defaultBufferLimit = 8 * 1024 * 1024;

  HttpRangeSource(
    this.uri, {
    this.blockSize = 64 * 1024,
    this.readAhead = 8,
    this.bufferLimit = defaultBufferLimit,
    this.retries = 3,
    this.retryDelay = const Duration(milliseconds: 400),
    this.checkCancelled,
  }) {
    if (uri.scheme != 'http' || uri.host.isEmpty) {
      throw ArgumentError.value(uri, 'uri', 'needs an http URL');
    }
    if (bufferLimit < 2 * readAhead * blockSize) {
      throw ArgumentError.value(bufferLimit, 'bufferLimit', 'too small');
    }
    _fetch(0);
  }

  final Uri uri;
  final int blockSize, readAhead, bufferLimit, retries;
  final Duration retryDelay;
  final void Function()? checkCancelled;

  int _length = -1;
  final _blocks = <int, Uint8List>{};
  int _held = 0;

  /// The block after the last fetched one: a miss there is sequential.
  int _runOn = -1;
  int _ahead = 1;
  RawSynchronousSocket? _socket;
  final _pending = BytesBuilder(copy: false);
  Uint8List _rest = Uint8List(0);

  /// The most bytes held at once, requests made and bytes received.
  int peakHeldBytes = 0, requests = 0, receivedBytes = 0, reconnects = 0;

  @override
  int get length => _length;
  @override
  bool get remote => true;

  @override
  void readInto(int offset, Uint8List buffer, int start, int count) {
    if (offset < 0 || count < 0 || offset > _length - count) {
      throw const FormatException('Audio offset exceeds stream bounds');
    }
    var done = 0;
    while (done < count) {
      final at = offset + done;
      final index = at ~/ blockSize;
      final block = _block(index);
      final within = at - index * blockSize;
      final n = math.min(count - done, block.length - within);
      if (n <= 0) throw const FormatException('Truncated audio stream');
      buffer.setRange(start + done, start + done + n, block, within);
      done += n;
    }
  }

  Uint8List _block(int index) {
    final hit = _blocks.remove(index);
    if (hit != null) return _blocks[index] = hit;
    _fetch(index);
    final fetched = _blocks.remove(index)!;
    return _blocks[index] = fetched;
  }

  void _fetch(int first) {
    // Read further ahead the longer reads run on; a probe fetches little.
    _ahead = first == _runOn ? math.min(readAhead, _ahead * 2) : 1;
    var last = first;
    while (last + 1 < first + _ahead &&
        (_length < 0 || (last + 1) * blockSize < _length) &&
        !_blocks.containsKey(last + 1)) {
      last++;
    }
    _runOn = last + 1;
    final from = first * blockSize;
    var to = (last + 1) * blockSize - 1;
    if (_length >= 0) to = math.min(to, _length - 1);
    final data = _get(from, to);
    for (var k = first; k * blockSize < from + data.length; k++) {
      final s = k * blockSize - from;
      final block = Uint8List.sublistView(
        data,
        s,
        math.min(data.length, s + blockSize),
      );
      final old = _blocks.remove(k);
      if (old != null) _held -= old.length;
      _blocks[k] = block;
      _held += block.length;
    }
    while (_held > bufferLimit && _blocks.length > 1) {
      final oldest = _blocks.keys.first;
      if (oldest == first) break;
      _held -= _blocks.remove(oldest)!.length;
    }
    peakHeldBytes = math.max(peakHeldBytes, _held);
  }

  Uint8List _get(int from, int to) {
    for (var attempt = 0; ; attempt++) {
      checkCancelled?.call();
      try {
        return _request(from, to);
      } on _Retry catch (e) {
        _drop();
        if (attempt >= retries) {
          throw NetworkSourceException(
            'The audio stream was interrupted (${e.reason})',
          );
        }
      } on SocketException catch (e) {
        _drop();
        if (attempt >= retries) {
          throw NetworkSourceException(
            'The audio stream was interrupted (${e.osError?.message ?? e.message})',
          );
        }
      }
      reconnects++;
      sleep(retryDelay * (attempt + 1));
    }
  }

  void _drop() {
    try {
      _socket?.closeSync();
    } on Object {
      // Already gone.
    }
    _socket = null;
    _rest = Uint8List(0);
  }

  @override
  void close() => _drop();

  Uint8List _request(int from, int to) {
    final socket = _socket ??= RawSynchronousSocket.connectSync(
      uri.host,
      uri.port,
    );
    requests++;
    final target = uri.hasQuery ? '${uri.path}?${uri.query}' : uri.path;
    socket.writeFromSync(
      latin1.encode(
        'GET ${target.isEmpty ? '/' : target} HTTP/1.1\r\n'
        'Host: ${uri.host}:${uri.port}\r\n'
        'Range: bytes=$from-$to\r\n'
        'Accept-Encoding: identity\r\n'
        'Connection: keep-alive\r\n\r\n',
      ),
    );
    final head = _readHead(socket);
    final lines = head.split('\r\n');
    final status = int.tryParse(
      lines.first.split(' ').elementAtOrNull(1) ?? '',
    );
    final headers = <String, String>{
      for (final line in lines.skip(1))
        if (line.indexOf(':') case final int i when i > 0)
          line.substring(0, i).trim().toLowerCase(): line
              .substring(i + 1)
              .trim(),
    };
    final chunked = (headers['transfer-encoding'] ?? '').contains('chunked');
    final declared = int.tryParse(headers['content-length'] ?? '');
    final wanted = to - from + 1;
    Uint8List body;
    if (status == 206) {
      final range = RegExp(
        r'bytes\s+(\d+)-(\d+)/(\d+|\*)',
      ).firstMatch(headers['content-range'] ?? '');
      if (range == null || int.parse(range[1]!) != from) {
        throw const NetworkSourceException(
          'The server answered a different range',
        );
      }
      if (range[3] == '*') {
        throw const NetworkSourceException('The stream has no known length');
      }
      final total = int.parse(range[3]!);
      if (_length < 0) _length = total;
      final n = int.parse(range[2]!) - from + 1;
      body = chunked ? _readChunked(socket) : _readBody(socket, declared ?? n);
    } else if (status == 200) {
      if (from != 0) {
        throw const NetworkSourceException(
          'The server cannot seek in this stream (no range support)',
        );
      }
      if (declared == null || chunked) {
        throw const NetworkSourceException('The stream has no known length');
      }
      if (_length < 0) _length = declared;
      // The whole resource follows; take what was asked and hang up.
      body = _readBody(socket, math.min(wanted, declared));
      _drop();
      return body;
    } else if (status == null) {
      throw const _Retry('no response');
    } else if (status >= 500 || status == 408 || status == 429) {
      throw _Retry('HTTP $status');
    } else {
      throw NetworkSourceException(
        'The server refused the stream (HTTP $status)',
      );
    }
    if ((headers['connection'] ?? '').toLowerCase() == 'close') _drop();
    receivedBytes += body.length;
    if (body.length < math.min(wanted, _length - from)) {
      throw const _Retry('short response');
    }
    return body;
  }

  int _readSome(RawSynchronousSocket s) {
    if (_rest.isNotEmpty) {
      _pending.add(_rest);
      final n = _rest.length;
      _rest = Uint8List(0);
      return n;
    }
    final got = s.readSync(math.max(1, math.min(s.available(), 65536)));
    if (got == null || got.isEmpty) return 0;
    _pending.add(got);
    return got.length;
  }

  String _readHead(RawSynchronousSocket s) {
    var data = Uint8List(0);
    while (true) {
      for (var i = 3; i < data.length; i++) {
        if (data[i] == 10 &&
            data[i - 1] == 13 &&
            data[i - 2] == 10 &&
            data[i - 3] == 13) {
          _rest = Uint8List.sublistView(data, i + 1);
          return latin1.decode(Uint8List.sublistView(data, 0, i - 3));
        }
      }
      if (data.length > 64 * 1024) throw const _Retry('oversized headers');
      if (_readSome(s) == 0) throw const _Retry('connection closed');
      data = Uint8List.fromList([...data, ..._pending.takeBytes()]);
    }
  }

  Uint8List _readBody(RawSynchronousSocket s, int count) {
    if (count > 64 * 1024 * 1024) {
      throw const NetworkSourceException('Oversized response');
    }
    final out = Uint8List(count);
    var have = 0;
    if (_rest.isNotEmpty) {
      final n = math.min(count, _rest.length);
      out.setRange(0, n, _rest);
      _rest = Uint8List.sublistView(_rest, n);
      have = n;
    }
    while (have < count) {
      final got = s.readIntoSync(out, have, count);
      if (got == 0) return Uint8List.sublistView(out, 0, have);
      have += got;
    }
    return out;
  }

  Uint8List _readChunked(RawSynchronousSocket s) {
    final out = BytesBuilder(copy: false);
    String line() {
      final bytes = <int>[];
      while (true) {
        if (_rest.isEmpty) {
          final got = s.readSync(1);
          if (got == null || got.isEmpty) {
            throw const _Retry('connection closed');
          }
          _rest = Uint8List.fromList(got);
        }
        final b = _rest[0];
        _rest = Uint8List.sublistView(_rest, 1);
        if (b == 10) break;
        if (b != 13) bytes.add(b);
        if (bytes.length > 1024) throw const _Retry('bad chunk');
      }
      return latin1.decode(bytes);
    }

    while (true) {
      final size = int.tryParse(line().split(';').first.trim(), radix: 16);
      if (size == null) throw const _Retry('bad chunk');
      if (size == 0) {
        while (line().isNotEmpty) {}
        return out.takeBytes();
      }
      final chunk = _readBody(s, size);
      if (chunk.length < size) throw const _Retry('short chunk');
      out.add(chunk);
      line();
      if (out.length > 64 * 1024 * 1024) {
        throw const NetworkSourceException('Oversized response');
      }
    }
  }
}
