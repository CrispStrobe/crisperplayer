// SPDX-License-Identifier: MIT
part of 'decoder.dart';

/// Frame positions of a constant-bitrate MP3, computed instead of scanned, so
/// a stream starts and seeks without reading the whole recording.
///
/// The computation is only trusted after frames in the middle and the run of
/// frames up to the exact end were found where it puts them. Anything else (a
/// variable bitrate, joined files) is refused: a guessed position would shift
/// bookmarks and resume points.
final class _CbrMp3Source implements _EncodedSource {
  _CbrMp3Source._(
    this.reader,
    this.header,
    this.start,
    this.end,
    this._bytesNum,
    this._bytesDen,
    this.sampleCount,
    this.trimStartFrames,
    this.totalFrames,
  );

  static const refusal =
      'This MP3 has a variable bitrate, so positions in the stream cannot be '
      'computed; download the book to play it';

  final _FileReader reader;
  final _FrameHeader header;
  final int start, end;

  // Average bytes per frame, as an exact fraction.
  final int _bytesNum, _bytesDen;
  @override
  final int sampleCount;
  @override
  final int trimStartFrames;
  @override
  final int totalFrames;
  int _cursorPacket = -1, _cursorOffset = 0;

  static _CbrMp3Source open(_FileReader reader) {
    final (:first, :offset, :end, :trimStart, :trimEnd) =
        _RawFrameSource.bounds(reader);
    if (first.codec != 1) {
      throw const FormatException(
        'ADTS AAC plays from downloaded files here; download the book to play '
        'it',
      );
    }
    if (offset + 7 > end) throw const FormatException('No audio frames');
    // The Info frame may use another bitrate; take the first audio frame's.
    final lead = _frameHeader(reader.bytes(offset, 7));
    if (lead == null ||
        lead.codec != 1 ||
        lead.sampleRate != first.sampleRate ||
        lead.channels != first.channels ||
        lead.frames != first.frames) {
      throw FormatException('Invalid or changing audio header at $offset');
    }
    _RawFrameSource.checkReservoir(reader, offset, lead);
    // Encoders pad frames to keep the exact average, or never pad at all.
    final (tail, tailFrames) = _tail(reader, lead, offset, end);
    for (final (num, den) in [
      (lead.frames ~/ 8 * lead.bitrate, lead.sampleRate),
      (lead.frames ~/ 8 * lead.bitrate ~/ lead.sampleRate, 1),
    ]) {
      final before = ((tail - offset) * den / num).round();
      final count = before + tailFrames;
      final total = count * lead.frames - trimStart - trimEnd;
      if (total < 0) continue;
      final source = _CbrMp3Source._(
        reader,
        lead,
        offset,
        end,
        num,
        den,
        count,
        trimStart,
        total,
      );
      if ((source._predict(before) - tail).abs() <= _slack &&
          [1, 2, 3].every((q) => source._locate(count * q ~/ 4) != null)) {
        return source;
      }
    }
    throw const FormatException(refusal);
  }

  /// Rounding and padding conventions move a frame by a byte or so.
  static const _slack = 2;

  /// The first frame of an unbroken run that ends exactly at [end], within
  /// the last part of the file, and the run's length.
  static (int, int) _tail(
    _FileReader reader,
    _FrameHeader lead,
    int start,
    int end,
  ) {
    final from = math.max(start, end - 8 * lead.bytes);
    for (var at = from; at < math.min(end, from + 2 * lead.bytes + 2); at++) {
      var offset = at, frames = 0;
      while (offset + 7 <= end) {
        final h = _frameHeader(reader.bytes(offset, 7));
        if (h == null || !_same(h, lead)) break;
        offset += h.bytes;
        frames++;
      }
      if (offset == end && frames > 0) return (at, frames);
    }
    throw const FormatException(refusal);
  }

  static bool _same(_FrameHeader a, _FrameHeader b) =>
      a.codec == b.codec &&
      a.bitrate == b.bitrate &&
      a.sampleRate == b.sampleRate &&
      a.channels == b.channels &&
      a.frames == b.frames;

  int _predict(int index) => start + index * _bytesNum ~/ _bytesDen;

  /// The frame [index] near its predicted offset, confirmed by its successor.
  (int, _FrameHeader)? _locate(int index) {
    final middle = _predict(index);
    for (final d in const [0, 1, -1, 2, -2]) {
      final at = middle + d;
      if (at < start || at + 7 > end) continue;
      final h = _frameHeader(reader.bytes(at, 7));
      if (h == null || !_same(h, header)) continue;
      final next = at + h.bytes;
      if (next == end) return (at, h);
      if (next + 7 > end) continue;
      final after = _frameHeader(reader.bytes(next, 7));
      if (after != null && _same(after, header)) return (at, h);
    }
    return null;
  }

  @override
  int get sampleRate => header.sampleRate;
  @override
  int get channels => header.channels;
  @override
  int get codec => 1;
  @override
  int get framesPerPacket => header.frames;
  @override
  bool get hasAdtsHeaders => false;
  @override
  String get format => 'mp3';

  @override
  _Packet packetAt(int index) {
    RangeError.checkValidIndex(index, this, 'index', sampleCount);
    int offset;
    _FrameHeader? h;
    if (index == _cursorPacket) {
      offset = _cursorOffset;
      h = offset + 7 <= end ? _frameHeader(reader.bytes(offset, 7)) : null;
      if (h == null || !_same(h, header) || offset + h.bytes > end) {
        throw const FormatException(refusal);
      }
    } else {
      final found = _locate(index);
      if (found == null) throw const FormatException(refusal);
      (offset, h) = found;
    }
    _cursorPacket = index + 1;
    _cursorOffset = offset + h.bytes;
    return _Packet(
      offset,
      h.bytes,
      index * framesPerPacket,
      framesPerPacket,
      mainBytes: h.mainBytes,
    );
  }
}
