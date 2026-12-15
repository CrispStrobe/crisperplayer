import 'dart:async';
import 'dart:collection';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'hls_audio.dart';
import 'hls_playlist.dart';

/// The last part of a live station, kept in memory so that a listener can
/// pause, go back and return to the broadcast. Nothing is written to disk.
///
/// Positions count the audio received since the station was opened, measured
/// by its MP3 or AAC frames: many stations send the first seconds in a burst,
/// so the time of arrival would be wrong.
final class LiveRecording {
  LiveRecording._(
    this._source,
    this.patience, {
    Duration? pauseLimit,
    this._byteLimit,
  }) : _pauseLimit = pauseLimit ?? window;

  /// For tests: records [source] instead of a station.
  factory LiveRecording.of(
    Stream<LiveAudio> source, {
    Duration patience = const Duration(seconds: 10),
    Duration? pauseLimit,
    int? byteLimit,
  }) => LiveRecording._(
    source,
    patience,
    pauseLimit: pauseLimit,
    byteLimit: byteLimit,
  ).._start();

  /// How much is kept, whichever is reached first.
  static Duration window = const Duration(minutes: 30);
  static int byteLimit = 48 << 20;

  /// What arrives this soon after opening is the station's head start.
  static Duration burst = const Duration(seconds: 3);

  /// Connects to [url]. Throws when the station refuses. The download ends
  /// after a pause of [pauseLimit], by default the [window].
  static Future<LiveRecording> open(
    HttpClient client,
    Uri url, {
    bool hls = false,
    Duration? pauseLimit,
    int? byteLimit,
  }) async {
    var target = url;
    for (var hops = 0; hops < 6; hops++) {
      if (target.scheme != 'http' && target.scheme != 'https') break;
      final request = await client.getUrl(target);
      request.followRedirects = false;
      request.headers
        ..set(HttpHeaders.acceptEncodingHeader, 'identity')
        ..set('icy-metadata', '1');
      final response = await request.close().timeout(
        const Duration(seconds: 20),
      );
      final location = response.headers.value(HttpHeaders.locationHeader);
      if (response.isRedirect && location != null) {
        await response.drain<void>();
        target = target.resolve(location);
        continue;
      }
      if (response.statusCode != HttpStatus.ok) {
        response.listen(null).cancel().ignore();
        throw HttpException(
          'The station refused the stream (HTTP ${response.statusCode})',
        );
      }
      final body = response.timeout(const Duration(seconds: 20));
      final type = response.headers.value(HttpHeaders.contentTypeHeader) ?? '';
      if (hls ||
          target.path.toLowerCase().contains('.m3u8') ||
          type.toLowerCase().contains('mpegurl')) {
        final text = BytesBuilder(copy: false);
        await for (final part in body) {
          text.add(part);
          if (text.length > 4 << 20) throw const FormatException('Too long');
        }
        final playlist = utf8.decode(text.takeBytes(), allowMalformed: true);
        if (!HlsPlaylist.matches(playlist)) {
          throw const FormatException('The station sends no audio');
        }
        final station = await HlsAudio.open(client, target, playlist);
        return LiveRecording._(
          station.audio(),
          station.patience,
          pauseLimit: pauseLimit,
          byteLimit: byteLimit,
        ).._start();
      }
      final interval = int.tryParse(
        response.headers.value('icy-metaint') ?? '',
      );
      return LiveRecording._(
        withoutIcyTitles(body, interval),
        const Duration(seconds: 20),
        pauseLimit: pauseLimit,
        byteLimit: byteLimit,
      ).._start();
    }
    throw HttpException('Too many redirects', uri: url);
  }

  final Stream<LiveAudio> _source;

  /// How long the station can be silent while all is well.
  final Duration patience;
  final Duration _pauseLimit;
  final int? _byteLimit;
  final _format = Completer<String?>();
  BytesBuilder? _opening = BytesBuilder();
  StreamSubscription<LiveAudio>? _subscription;
  final _age = Stopwatch();
  final _pieces = ListQueue<_Piece>();
  final _frames = LiveFrames();
  int _firstPiece = 0, _bytes = 0, _listeners = 0;
  Duration _end = Duration.zero, _lead = const Duration(seconds: 2);
  Completer<void> _news = Completer<void>();
  Timer? _abandoned;
  bool _done = false;

  /// The oldest position still kept, and the newest one received.
  Duration get start => _pieces.isEmpty ? _end : _pieces.first.start;
  Duration get end => _end;

  /// Where a listener who wants the broadcast itself starts: a little before
  /// the [end], so that there is something to buffer.
  Duration get live {
    final at = _end - _lead;
    return at < start ? start : at;
  }

  /// Whether listening can go on from [at]. Once the station has ended, the
  /// last few seconds are not worth returning to.
  bool keeps(Duration at) =>
      at >= start && at < (_done ? _end - const Duration(seconds: 10) : _end);

  /// The type of the audio, `audio/mpeg` or `audio/aac`, as soon as it is
  /// known; null for anything else, which cannot be kept by time.
  Future<String?> get format => _format.future;

  void _sniff(Uint8List audio) {
    final opening = _opening;
    if (opening == null) return;
    opening.add(audio);
    final type = LiveFrames.typeOf(opening.toBytes());
    // Three frames of the highest bitrates fit many times over.
    if (type == null && opening.length < 64 << 10) return;
    _opening = null;
    _format.complete(type);
  }

  /// The station ended or was closed. What was kept can still be played.
  bool get done => _done;

  void _start() {
    _age.start();
    _watchForListeners();
    _subscription = _source.listen(
      (part) => _add(part.audio, part.title),
      onError: (Object _) => _finish(),
      onDone: _finish,
      cancelOnError: true,
    );
  }

  void _add(Uint8List audio, String? title) {
    _sniff(audio);
    for (final (data, duration) in _frames.add(audio)) {
      _pieces.add(_Piece(data, title, _end, duration));
      _end += duration;
      _bytes += data.length;
    }
    if (_age.elapsed < burst && _end > _lead) _lead = _end;
    while (_pieces.length > 1 &&
        (_bytes > (_byteLimit ?? byteLimit) ||
            _end - _pieces.first.start > window)) {
      _bytes -= _pieces.removeFirst().data.length;
      _firstPiece++;
    }
    _notify();
  }

  void _notify() {
    final news = _news;
    _news = Completer<void>();
    news.complete();
  }

  void _finish() {
    if (_done) return;
    _done = true;
    _age.stop();
    if (_opening != null) {
      _opening = null;
      _format.complete(null);
    }
    _notify();
  }

  /// Nobody listens: a pause. After a while the download ends; by default once
  /// there is nothing left to return to.
  void _watchForListeners() {
    _abandoned?.cancel();
    if (_listeners == 0) _abandoned = Timer(_pauseLimit, close);
  }

  int _indexOf(Duration at) {
    var index = _firstPiece;
    for (final piece in _pieces) {
      if (piece.start + piece.duration > at) break;
      index++;
    }
    return index;
  }

  /// Where listening from [at] really begins: at a piece that is still kept.
  Duration positionFor(Duration at) {
    final i = _indexOf(at) - _firstPiece;
    return i < _pieces.length ? _pieces.elementAt(i).start : _end;
  }

  /// The audio from [at] on, as fast as it is read, and then the broadcast as
  /// it arrives. A listener who is overtaken by the window continues with the
  /// oldest audio still kept.
  Stream<LiveAudio> listen(Duration at) async* {
    _listeners++;
    _abandoned?.cancel();
    try {
      var next = _indexOf(at);
      while (true) {
        if (next < _firstPiece) next = _firstPiece;
        if (next - _firstPiece < _pieces.length) {
          // Nearly always the last one; the queue has constant-time access.
          final piece = _pieces.elementAt(next++ - _firstPiece);
          yield (audio: piece.data, title: piece.title);
        } else if (_done) {
          return;
        } else {
          await _news.future;
        }
      }
    } finally {
      _listeners--;
      if (!_done) _watchForListeners();
    }
  }

  /// Ends the download and forgets the audio.
  void close() {
    _abandoned?.cancel();
    _subscription?.cancel().ignore();
    _firstPiece += _pieces.length;
    _pieces.clear();
    _bytes = 0;
    _finish();
  }
}

final class _Piece {
  _Piece(this.data, this.title, this.start, this.duration);
  final Uint8List data;
  final String? title;
  final Duration start, duration;
}

/// Cuts an MP3 or ADTS stream into pieces of whole frames, about half a second
/// each, with their playing time. Anything else passes through as it is, with
/// no playing time: the decoder says what is wrong with it.
final class LiveFrames {
  Uint8List _rest = Uint8List(0);

  List<(Uint8List, Duration)> add(Uint8List data) {
    if (_rest.isNotEmpty) {
      data =
          (BytesBuilder(copy: false)
                ..add(_rest)
                ..add(data))
              .takeBytes();
    }
    final out = <(Uint8List, Duration)>[];
    var from = 0, at = 0, micros = 0;
    void cut() {
      if (at == from) return;
      out.add((
        Uint8List.fromList(Uint8List.sublistView(data, from, at)),
        Duration(microseconds: micros),
      ));
      from = at;
      micros = 0;
    }

    while (at + 7 <= data.length) {
      final frame = _frame(data, at);
      if (frame == null) {
        at++;
        continue;
      }
      if (at + frame.bytes > data.length) break;
      at += frame.bytes;
      micros += frame.micros;
      if (micros >= 500000) cut();
    }
    cut();
    _rest = Uint8List.fromList(Uint8List.sublistView(data, at));
    return out;
  }

  /// `audio/mpeg` or `audio/aac` if [data] holds three frames in a row, which
  /// chance does not produce; else null.
  static String? typeOf(Uint8List data) {
    for (var from = 0; from + 7 <= data.length; from++) {
      var at = from, frames = 0;
      while (frames < 3 && at + 7 <= data.length) {
        final frame = _frame(data, at);
        // The same kind each time: bits 1 and 2 of the second byte tell.
        if (frame == null || (data[at + 1] ^ data[from + 1]) & 0xfe != 0) break;
        at += frame.bytes;
        frames++;
      }
      if (frames == 3) {
        return data[from + 1] & 0xf6 == 0xf0 ? 'audio/aac' : 'audio/mpeg';
      }
    }
    return null;
  }

  static const _aacRates = [
    96000, 88200, 64000, 48000, 44100, 32000, 24000, //
    22050, 16000, 12000, 11025, 8000, 7350,
  ];
  static const _v1 = [
    0, 32, 40, 48, 56, 64, 80, 96, 112, 128, 160, 192, 224, 256, 320, //
  ];
  static const _v2 = [
    0, 8, 16, 24, 32, 40, 48, 56, 64, 80, 96, 112, 128, 144, 160, //
  ];

  static ({int bytes, int micros})? _frame(Uint8List d, int at) {
    if (d[at] != 0xff || d[at + 1] & 0xe0 != 0xe0) return null;
    final b1 = d[at + 1], b2 = d[at + 2];
    if (b1 & 0xf6 == 0xf0) {
      final rate = b2 >> 2 & 15;
      final size = (d[at + 3] & 3) << 11 | d[at + 4] << 3 | d[at + 5] >> 5;
      if (rate >= _aacRates.length || size < 7) return null;
      return (bytes: size, micros: 1024000000 ~/ _aacRates[rate]);
    }
    final version = b1 >> 3 & 3, bitrate = b2 >> 4, rateIndex = b2 >> 2 & 3;
    if (version == 1 ||
        b1 >> 1 & 3 != 1 ||
        bitrate == 0 ||
        bitrate == 15 ||
        rateIndex == 3) {
      return null;
    }
    final rate =
        const [44100, 48000, 32000][rateIndex] ~/
        (version == 3
            ? 1
            : version == 2
            ? 2
            : 4);
    final samples = version == 3 ? 1152 : 576;
    final kbps = (version == 3 ? _v1 : _v2)[bitrate];
    return (
      bytes: samples ~/ 8 * kbps * 1000 ~/ rate + (b2 >> 1 & 1),
      micros: samples * 1000000 ~/ rate,
    );
  }
}

/// Takes the title blocks out of an ICY stream: the reverse of
/// [withIcyTitles]. Without an [interval] there are none.
Stream<LiveAudio> withoutIcyTitles(
  Stream<List<int>> source,
  int? interval,
) async* {
  if (interval == null || interval <= 0 || interval > 1 << 20) {
    await for (final part in source) {
      yield (audio: _bytesOf(part), title: null);
    }
    return;
  }
  var audioLeft = interval, blockLeft = -1;
  final block = BytesBuilder();
  String? title;
  await for (final part in source) {
    final data = _bytesOf(part);
    var at = 0;
    while (at < data.length) {
      if (audioLeft > 0) {
        final end = at + audioLeft < data.length ? at + audioLeft : data.length;
        yield (audio: Uint8List.sublistView(data, at, end), title: title);
        audioLeft -= end - at;
        at = end;
      } else if (blockLeft < 0) {
        blockLeft = data[at++] * 16;
        if (blockLeft == 0) {
          blockLeft = -1;
          audioLeft = interval;
        }
      } else {
        final end = at + blockLeft < data.length ? at + blockLeft : data.length;
        block.add(Uint8List.sublistView(data, at, end));
        blockLeft -= end - at;
        at = end;
        if (blockLeft > 0) continue;
        title = _icyTitle(block.takeBytes(), title);
        blockLeft = -1;
        audioLeft = interval;
      }
    }
  }
}

Uint8List _bytesOf(List<int> part) =>
    part is Uint8List ? part : Uint8List.fromList(part);

String? _icyTitle(Uint8List block, String? before) {
  String text;
  try {
    text = utf8.decode(block);
  } on FormatException {
    text = latin1.decode(block);
  }
  final match = RegExp(r"StreamTitle='(.*?)';", dotAll: true).firstMatch(text);
  if (match == null) return before;
  final title = match[1]!.trim();
  return title.isEmpty ? null : title;
}
