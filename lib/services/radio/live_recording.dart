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
/// by its MP3 or AAC frames or by its Ogg pages: many stations send the first
/// seconds in a burst, so the time of arrival would be wrong.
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
      onDone: () {
        // A FLAC frame ends where the next begins; the last one at the end.
        _store(_frames.finish(), _title);
        _finish();
      },
      cancelOnError: true,
    );
  }

  String? _title;

  void _add(Uint8List audio, String? title) {
    _sniff(audio);
    _title = title;
    _store(_frames.pieces(audio), title);
  }

  void _store(List<LivePiece> pieces, String? title) {
    for (final piece in pieces) {
      _pieces.add(
        _Piece(
          piece.data,
          title,
          _end,
          piece.duration,
          piece.headers,
          piece.granule,
        ),
      );
      _end += piece.duration;
      final data = piece.data;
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
      var first = true;
      var shift = 0;
      while (true) {
        if (next < _firstPiece) next = _firstPiece;
        if (next - _firstPiece < _pieces.length) {
          // Nearly always the last one; the queue has constant-time access.
          final piece = _pieces.elementAt(next++ - _firstPiece);
          // Ogg: a listener who starts within a stream needs its headers.
          final headers = piece.headers;
          if (first && headers != null) {
            yield (audio: headers, title: piece.title);
            // Players time Ogg by its granules and FLAC by its frame
            // numbers: start this stream at 0, as if it began here.
            if (piece.granule > 0) shift = piece.granule;
          }
          // A new stream (its headers) counts from 0 by itself.
          if (headers == null) shift = 0;
          first = false;
          yield (
            audio: shift > 0 ? _shift(piece.data, shift) : piece.data,
            title: piece.title,
          );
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
  _Piece(
    this.data,
    this.title,
    this.start,
    this.duration,
    this.headers,
    this.granule,
  );

  /// For Ogg audio: the granule position at the start of the piece, if known.
  final int granule;
  final Uint8List data;

  /// For Ogg audio: the header pages of the stream it belongs to.
  final Uint8List? headers;
  final String? title;
  final Duration start, duration;
}

/// A piece of a kept station: whole frames or Ogg pages, and their playing
/// time. Ogg audio pieces name the header pages of their stream.
typedef LivePiece = ({
  Uint8List data,
  Duration duration,
  Uint8List? headers,
  int granule,
});

/// Cuts an MP3 or ADTS stream into pieces of whole frames, about half a second
/// each, with their playing time; an Ogg Vorbis or Opus stream into pieces of
/// whole pages. Anything else passes through as it is, with no playing time:
/// the decoder says what is wrong with it.
final class LiveFrames {
  Uint8List _rest = Uint8List(0);
  _OggTimer? _ogg;
  _FlacTimer? _flac;

  /// What is held back until the end of the stream: FLAC's last frame.
  List<LivePiece> finish() => _flac?.finish() ?? const [];
  bool _decided = false;

  List<(Uint8List, Duration)> add(Uint8List data) => [
    for (final piece in pieces(data)) (piece.data, piece.duration),
  ];

  List<LivePiece> pieces(Uint8List data) {
    if (!_decided) {
      if (_rest.length + data.length < 4) {
        _rest = Uint8List.fromList([..._rest, ...data]);
        return const [];
      }
      final head = Uint8List.fromList([..._rest, ...data.take(4)]);
      _decided = true;
      // Ogg stations start with a page; so does the app's relay.
      if (_isOgg(head, 0)) _ogg = _OggTimer();
      if (_text(head, 0, 'fLaC')) _flac = _FlacTimer();
    }
    if (_flac case final flac?) {
      if (_rest.isNotEmpty) {
        data = Uint8List.fromList([..._rest, ...data]);
        _rest = Uint8List(0);
      }
      return flac.add(data);
    }
    if (_ogg case final ogg?) {
      if (_rest.isNotEmpty) {
        data = Uint8List.fromList([..._rest, ...data]);
        _rest = Uint8List(0);
      }
      return ogg.add(data);
    }
    return [
      for (final (data, duration) in _frames(data))
        (data: data, duration: duration, headers: null, granule: -1),
    ];
  }

  List<(Uint8List, Duration)> _frames(Uint8List data) {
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
  /// chance does not produce; `audio/ogg` if it begins a Vorbis, Opus or FLAC
  /// stream in Ogg; `audio/flac` for a FLAC stream; else null.
  static String? typeOf(Uint8List data) {
    if (_text(data, 0, 'fLaC')) {
      return _FlacTimer.streamInfo(data) == null ? null : 'audio/flac';
    }
    if (_isOgg(data, 0)) {
      final page = _OggTimer.page(data, 0);
      if (page == null) return null;
      final packet = Uint8List.sublistView(data, page.bodyAt);
      return page.flags & 2 != 0 &&
              (_text(packet, 0, 'OpusHead') ||
                  _text(packet, 1, 'vorbis') ||
                  _OggTimer._flacHead(packet))
          ? 'audio/ogg'
          : null;
    }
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

bool _isOgg(Uint8List data, int at) => _text(data, at, 'OggS');

bool _text(Uint8List data, int at, String text) {
  if (at < 0 || at + text.length > data.length) return false;
  for (var i = 0; i < text.length; i++) {
    if (data[at + i] != text.codeUnitAt(i)) return false;
  }
  return true;
}

/// Times an Ogg Vorbis or Opus stream by the granule positions of its pages:
/// the samples up to the end of the page. Each stream (stations start a new
/// one at every title) begins with header pages; they are kept together as
/// one piece of no playing time, and every audio piece points to them.
final class _OggTimer {
  Uint8List _rest = Uint8List(0);
  int _rate = 0;
  bool _opus = false, _flac = false;

  /// The first packet of an Ogg FLAC stream, with its STREAMINFO.
  static bool _flacHead(Uint8List packet) =>
      packet.length >= 51 &&
      packet[0] == 0x7f &&
      _text(packet, 1, 'FLAC') &&
      _text(packet, 9, 'fLaC');

  /// Header packets still to come in the current stream.
  int _headersLeft = 0;
  final _headerPages = BytesBuilder();
  Uint8List? _headers;
  int? _granule;
  final _audio = BytesBuilder();
  int _micros = 0;
  int _granuleBefore = -1, _pieceGranule = -1;

  /// A page at [at]: where its body starts and where it ends, or null if
  /// [data] does not hold all of it yet.
  static ({int bodyAt, int end, int flags, int granule, int segments})? page(
    Uint8List data,
    int at,
  ) {
    if (at + 27 > data.length) return null;
    final segments = data[at + 26];
    final bodyAt = at + 27 + segments;
    if (bodyAt > data.length) return null;
    var end = bodyAt;
    for (var i = 0; i < segments; i++) {
      end += data[at + 27 + i];
    }
    if (end > data.length) return null;
    return (
      bodyAt: bodyAt,
      end: end,
      flags: data[at + 5],
      granule: ByteData.sublistView(
        data,
        at + 6,
        at + 14,
      ).getInt64(0, Endian.little),
      segments: segments,
    );
  }

  List<LivePiece> add(Uint8List data) {
    if (_rest.isNotEmpty) data = Uint8List.fromList([..._rest, ...data]);
    final out = <LivePiece>[];
    var at = 0;
    while (true) {
      if (!_isOgg(data, at)) {
        // Lost the framing: find the next page.
        final next = _next(data, at + 1);
        if (next < 0) {
          at = data.length < 3 ? 0 : data.length - 3;
          break;
        }
        at = next;
        continue;
      }
      final p = page(data, at);
      if (p == null) break;
      final bytes = Uint8List.fromList(Uint8List.sublistView(data, at, p.end));
      _page(bytes, p, out);
      at = p.end;
    }
    _cut(out);
    _rest = Uint8List.fromList(Uint8List.sublistView(data, at));
    return out;
  }

  static int _next(Uint8List data, int from) {
    for (var i = from; i + 4 <= data.length; i++) {
      if (data[i] == 0x4f && _isOgg(data, i)) return i;
    }
    return -1;
  }

  void _page(
    Uint8List bytes,
    ({int bodyAt, int end, int flags, int granule, int segments}) p,
    List<LivePiece> out,
  ) {
    final bodyAt = p.bodyAt - (p.end - bytes.length);
    if (p.flags & 2 != 0) {
      // A new stream: its first packet says which codec, and so how many
      // header packets follow and the sample rate.
      _cut(out);
      final first = Uint8List.sublistView(bytes, bodyAt);
      _opus = _text(first, 0, 'OpusHead');
      _flac = _flacHead(first);
      _rate = _opus
          ? 48000
          : _flac
          ? first[27] << 12 | first[28] << 4 | first[29] >> 4
          : first.length >= 16 && _text(first, 1, 'vorbis')
          ? ByteData.sublistView(first, 12, 16).getUint32(0, Endian.little)
          : 0;
      // FLAC states how many metadata packets follow its first one.
      _headersLeft = _rate == 0
          ? 0
          : _opus
          ? 2
          : _flac
          ? 1 + (first[7] << 8 | first[8])
          : 3;
      _headerPages.clear();
      _headers = null;
      _granule = null;
    }
    if (_headersLeft > 0) {
      _headerPages.add(bytes);
      for (var i = 0; i < p.segments; i++) {
        if (bytes[27 + i] < 255) _headersLeft--;
      }
      if (_headersLeft <= 0) {
        _headersLeft = 0;
        _headers = _headerPages.takeBytes();
        out.add((
          data: _headers!,
          duration: Duration.zero,
          headers: null,
          granule: -1,
        ));
      }
      return;
    }
    var samples = 0;
    final granule = p.granule;
    _granuleBefore = _granule ?? -1;
    if (granule >= 0) {
      final last = _granule;
      if (last != null) {
        samples = granule - last;
      } else if (_opus) {
        samples = _opusSamples(bytes, bodyAt);
      } else if (_flac) {
        samples = _flacSamples(bytes, bodyAt);
      }
      _granule = granule;
    }
    if (_audio.isEmpty) _pieceGranule = _granuleBefore;
    _audio.add(bytes);
    if (_rate > 0 && samples > 0 && samples < _rate * 60) {
      _micros += samples * 1000000 ~/ _rate;
    }
    if (_micros >= 500000) _cut(out);
  }

  /// The playing time of the Opus packets that end on a page, from their
  /// table-of-contents bytes (RFC 6716, 3.1).
  static int _opusSamples(Uint8List page, int bodyAt) {
    var samples = 0, at = bodyAt, start = bodyAt;
    for (var i = 0; i < page[26]; i++) {
      at += page[27 + i];
      if (page[27 + i] == 255) continue;
      if (at > start) {
        final toc = page[start], config = toc >> 3;
        final frame = config < 12
            ? const [480, 960, 1920, 2880][config & 3]
            : config < 16
            ? const [480, 960][config & 1]
            : const [120, 240, 480, 960][config & 3];
        final count = switch (toc & 3) {
          0 => 1,
          3 => at > start + 1 ? page[start + 1] & 0x3f : 0,
          _ => 2,
        };
        samples += frame * count;
      }
      start = at;
    }
    return samples;
  }

  /// The block sizes of the FLAC frames that begin on a page, where the frame
  /// header states them directly (all but the uncommon 8- and 16-bit codes).
  static int _flacSamples(Uint8List page, int bodyAt) {
    var samples = 0, at = bodyAt, start = bodyAt;
    for (var i = 0; i < page[26]; i++) {
      at += page[27 + i];
      if (page[27 + i] == 255) continue;
      if (at > start + 2 &&
          page[start] == 0xff &&
          page[start + 1] & 0xfe == 0xf8) {
        final code = page[start + 2] >> 4;
        samples += switch (code) {
          1 => 192,
          >= 2 && <= 5 => 576 << (code - 2),
          >= 8 => 256 << (code - 8),
          _ => 0,
        };
      }
      start = at;
    }
    return samples;
  }

  void _cut(List<LivePiece> out) {
    if (_audio.isEmpty) return;
    out.add((
      data: _audio.takeBytes(),
      duration: Duration(microseconds: _micros),
      headers: _headers,
      granule: _pieceGranule,
    ));
    _micros = 0;
  }
}

/// [pages] with each granule position moved back by [shift], CRCs renewed.
Uint8List _shiftGranules(Uint8List pages, int shift) {
  final out = Uint8List.fromList(pages);
  final b = ByteData.sublistView(out);
  var at = 0;
  while (at + 27 <= out.length && _isOgg(out, at)) {
    final page = _OggTimer.page(out, at);
    if (page == null) break;
    final granule = b.getInt64(at + 6, Endian.little);
    if (granule >= shift) b.setInt64(at + 6, granule - shift, Endian.little);
    b.setUint32(at + 22, 0, Endian.little);
    b.setUint32(
      at + 22,
      _oggCrc(Uint8List.sublistView(out, at, page.end)),
      Endian.little,
    );
    at = page.end;
  }
  return out;
}

final _crcTable = () {
  final table = Uint32List(256);
  for (var i = 0; i < 256; i++) {
    var r = i << 24;
    for (var k = 0; k < 8; k++) {
      r = (r & 0x80000000) != 0 ? (r << 1) ^ 0x04c11db7 : r << 1;
      r &= 0xffffffff;
    }
    table[i] = r;
  }
  return table;
}();

int _oggCrc(Uint8List page) {
  var crc = 0;
  for (final byte in page) {
    crc = ((crc << 8) & 0xffffffff) ^ _crcTable[((crc >> 24) ^ byte) & 0xff];
  }
  return crc;
}

/// Cuts a FLAC stream (not in Ogg) into whole frames, timed by their block
/// sizes. The `fLaC` marker and metadata blocks are kept together as one
/// piece of no playing time, and every audio piece points to them. A frame
/// ends where the next valid frame header begins, so each is held back until
/// then, and the last until [finish].
final class _FlacTimer {
  Uint8List _rest = Uint8List(0);
  bool _inHeaders = true;
  Uint8List? _headers;
  int _rate = 0, _minFrame = 0;
  final _audio = BytesBuilder();
  int _micros = 0;

  /// The coded number of the current piece's first frame.
  int _pieceNumber = -1;

  /// STREAMINFO's 34 bytes, if [data] begins with `fLaC` and holds them.
  static Uint8List? streamInfo(Uint8List data) =>
      data.length >= 42 && _text(data, 0, 'fLaC') && data[4] & 0x7f == 0
      ? Uint8List.sublistView(data, 8, 42)
      : null;

  List<LivePiece> add(Uint8List data) {
    if (_rest.isNotEmpty) data = Uint8List.fromList([..._rest, ...data]);
    final out = <LivePiece>[];
    var at = 0;
    if (_inHeaders) {
      at = _metadata(data);
      if (at < 0) {
        _rest = data;
        return out;
      }
      _headers = Uint8List.fromList(Uint8List.sublistView(data, 0, at));
      _inHeaders = false;
      out.add((
        data: _headers!,
        duration: Duration.zero,
        headers: null,
        granule: -1,
      ));
    }
    while (true) {
      final frame = _frameHeader(data, at);
      if (frame == null) {
        // Not at a frame: find the next one.
        final next = _nextFrame(data, at + 1);
        if (next < 0) {
          at = data.length > 16 ? data.length - 16 : at;
          break;
        }
        at = next;
        continue;
      }
      final next = _nextFrame(data, at + (_minFrame > 6 ? _minFrame : 6));
      if (next < 0) {
        // Not whole yet; damage so long that it cannot be a frame is dropped.
        if (data.length - at > 4 << 20) at = data.length - 16;
        break;
      }
      _take(Uint8List.sublistView(data, at, next), frame, out);
      at = next;
    }
    _cut(out);
    _rest = Uint8List.fromList(Uint8List.sublistView(data, at));
    return out;
  }

  List<LivePiece> finish() {
    final out = <LivePiece>[];
    final frame = _inHeaders ? null : _frameHeader(_rest, 0);
    if (frame != null) _take(_rest, frame, out);
    _rest = Uint8List(0);
    _cut(out);
    return out;
  }

  /// Where the audio frames begin after the metadata, or -1 before then.
  int _metadata(Uint8List data) {
    final info = streamInfo(data);
    if (info == null) return -1;
    _rate = info[10] << 12 | info[11] << 4 | info[12] >> 4;
    _minFrame = info[4] << 16 | info[5] << 8 | info[6];
    var at = 4;
    while (at + 4 <= data.length) {
      final last = data[at] & 0x80 != 0;
      at += 4 + (data[at + 1] << 16 | data[at + 2] << 8 | data[at + 3]);
      if (at > data.length) return -1;
      if (last) return at;
    }
    return -1;
  }

  void _take(Uint8List frame, int samples, List<LivePiece> out) {
    if (_audio.isEmpty) _pieceNumber = _header(frame, 0)?.number ?? -1;
    _audio.add(frame);
    if (_rate > 0) _micros += samples * 1000000 ~/ _rate;
    if (_micros >= 500000) _cut(out);
  }

  int _nextFrame(Uint8List data, int from) {
    for (var i = from; i + 16 <= data.length; i++) {
      if (data[i] == 0xff && _frameHeader(data, i) != null) return i;
    }
    return -1;
  }

  /// The block size of a valid frame header at [at] (its CRC-8 checked), or
  /// null.
  static int? _frameHeader(Uint8List d, int at) => _header(d, at)?.samples;

  /// A valid frame header at [at]: its block size, its coded number (frame
  /// number, or sample number with variable block sizes) and where that
  /// number and the CRC-8 are.
  static _FlacHeader? _header(Uint8List d, int at) {
    if (at + 16 > d.length || d[at] != 0xff || d[at + 1] & 0xfe != 0xf8) {
      return null;
    }
    final blockCode = d[at + 2] >> 4, rateCode = d[at + 2] & 15;
    final channels = d[at + 3] >> 4, bits = d[at + 3] >> 1 & 7;
    if (blockCode == 0 || rateCode == 15 || channels > 10 || bits == 3) {
      return null;
    }
    if (d[at + 3] & 1 != 0) return null;
    var i = at + 4;
    final lead = d[i];
    final extra = lead < 0x80
        ? 0
        : lead & 0xe0 == 0xc0
        ? 1
        : lead & 0xf0 == 0xe0
        ? 2
        : lead & 0xf8 == 0xf0
        ? 3
        : lead & 0xfc == 0xf8
        ? 4
        : lead & 0xfe == 0xfc
        ? 5
        : lead == 0xfe
        ? 6
        : -1;
    if (extra < 0) return null;
    var number = extra == 0 ? lead : lead & (0x3f >> extra);
    for (var k = 1; k <= extra; k++) {
      if (d[i + k] & 0xc0 != 0x80) return null;
      number = number << 6 | d[i + k] & 0x3f;
    }
    i += 1 + extra;
    var samples = switch (blockCode) {
      1 => 192,
      >= 2 && <= 5 => 576 << (blockCode - 2),
      >= 8 => 256 << (blockCode - 8),
      _ => 0,
    };
    if (blockCode == 6) samples = d[i++] + 1;
    if (blockCode == 7) {
      samples = (d[i] << 8 | d[i + 1]) + 1;
      i += 2;
    }
    if (rateCode == 12) i += 1;
    if (rateCode == 13 || rateCode == 14) i += 2;
    if (_crc8(d, at, i) != d[i]) return null;
    return (
      samples: samples,
      number: number,
      numberAt: at + 4,
      numberEnd: at + 5 + extra,
      crcAt: i,
    );
  }

  void _cut(List<LivePiece> out) {
    if (_audio.isEmpty) return;
    out.add((
      data: _audio.takeBytes(),
      duration: Duration(microseconds: _micros),
      headers: _headers,
      granule: _pieceNumber,
    ));
    _micros = 0;
  }
}

typedef _FlacHeader = ({
  int samples,
  int number,
  int numberAt,
  int numberEnd,
  int crcAt,
});

/// Ogg pages or FLAC frames with their numbering moved back by [shift].
Uint8List _shift(Uint8List data, int shift) =>
    _isOgg(data, 0) ? _shiftGranules(data, shift) : _shiftFlac(data, shift);

/// [frames], whole FLAC frames, each renumbered by [shift] with both CRCs
/// renewed. The number is UTF-8-like coded, so a frame may get shorter.
Uint8List _shiftFlac(Uint8List frames, int shift) {
  final out = BytesBuilder();
  var at = 0;
  while (at < frames.length) {
    final header = _FlacTimer._header(frames, at);
    if (header == null) {
      out.add(Uint8List.sublistView(frames, at));
      break;
    }
    var end = frames.length;
    for (var i = at + 6; i + 16 <= frames.length; i++) {
      if (frames[i] == 0xff && _FlacTimer._header(frames, i) != null) {
        end = i;
        break;
      }
    }
    final number = header.number - shift;
    if (number < 0 || end - at < 2) {
      out.add(Uint8List.sublistView(frames, at, end));
      at = end;
      continue;
    }
    final head = BytesBuilder()
      ..add(Uint8List.sublistView(frames, at, header.numberAt))
      ..add(_codedNumber(number))
      ..add(Uint8List.sublistView(frames, header.numberEnd, header.crcAt));
    final h = head.takeBytes();
    final frame = Uint8List(h.length + 1 + (end - header.crcAt - 1));
    frame.setAll(0, h);
    frame[h.length] = _crc8(h, 0, h.length);
    frame.setRange(
      h.length + 1,
      frame.length,
      Uint8List.sublistView(frames, header.crcAt + 1, end),
    );
    final crc = _crc16(frame, frame.length - 2);
    frame[frame.length - 2] = crc >> 8;
    frame[frame.length - 1] = crc & 0xff;
    out.add(frame);
    at = end;
  }
  return out.takeBytes();
}

/// FLAC's UTF-8-like number coding, up to 36 bits.
List<int> _codedNumber(int v) {
  if (v < 0x80) return [v];
  var extra = v < 0x800
      ? 1
      : v < 0x10000
      ? 2
      : v < 0x200000
      ? 3
      : v < 0x4000000
      ? 4
      : v < 0x80000000
      ? 5
      : 6;
  final out = List<int>.filled(extra + 1, 0);
  for (var k = extra; k >= 1; k--) {
    out[k] = 0x80 | v & 0x3f;
    v >>= 6;
  }
  out[0] = extra == 6 ? 0xfe : (0xff00 >> (extra + 1)) & 0xff | v;
  return out;
}

int _crc8(Uint8List d, int from, int to) {
  var crc = 0;
  for (var k = from; k < to; k++) {
    crc ^= d[k];
    for (var b = 0; b < 8; b++) {
      crc = (crc & 0x80) != 0 ? ((crc << 1) ^ 0x07) & 0xff : (crc << 1) & 0xff;
    }
  }
  return crc;
}

int _crc16(Uint8List d, int length) {
  var crc = 0;
  for (var k = 0; k < length; k++) {
    crc ^= d[k] << 8;
    for (var b = 0; b < 8; b++) {
      crc = (crc & 0x8000) != 0
          ? ((crc << 1) ^ 0x8005) & 0xffff
          : (crc << 1) & 0xffff;
    }
  }
  return crc;
}
