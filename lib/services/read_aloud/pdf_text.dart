import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:pointycastle/export.dart';

import 'text_document.dart';

/// Text from a text-based PDF, for reading aloud (CP-10).
///
/// Reads the PDF's own objects (no renderer): pages in page-tree order, text
/// in content-stream order, decoded through each font's ToUnicode map or its
/// simple encoding. Glyph positions group text into lines, and lines into
/// paragraphs by spacing, indents, short last lines and font size. Running
/// headers, footers and page numbers are left out. The outline, if any,
/// names the sections; otherwise every ten pages make one.
///
/// Scanned PDFs without a text layer and password-protected PDFs are
/// refused with a [FormatException] that says so.
class PdfText {
  PdfText._();

  static const maxPages = 5000;

  /// Lines as found, with positions, for diagnosing a layout.
  static List<String> debugLines(List<int> bytes) {
    final file = _PdfFile(Uint8List.fromList(bytes));
    final out = <String>[];
    final pages = file.pages();
    for (var i = 0; i < pages.length; i++) {
      final sink = _LineSink(i);
      file.runPage(pages[i], sink);
      sink.finish();
      for (final l in sink.lines) {
        out.add(
          'p$i y=${l.y.toStringAsFixed(1)} x=${l.x.toStringAsFixed(1)}-'
          '${l.end.toStringAsFixed(1)} s=${l.size.toStringAsFixed(1)} ${l.text}',
        );
      }
    }
    return out;
  }

  static TextDocument read(List<int> bytes, {String fallbackTitle = 'Book'}) {
    final file = _PdfFile(
      bytes is Uint8List ? bytes : Uint8List.fromList(bytes),
    );
    final pages = file.pages();
    if (pages.isEmpty) throw const FormatException('This PDF has no pages.');
    if (pages.length > maxPages) {
      throw const FormatException('This PDF has too many pages.');
    }
    final layout = <_PageLines>[];
    for (var i = 0; i < pages.length; i++) {
      final sink = _LineSink(i);
      try {
        file.runPage(pages[i], sink);
      } on _TooMuch {
        rethrow;
      } on Object {
        // A broken page loses its text; the rest of the book stays readable.
      }
      sink.finish();
      layout.add(_PageLines(i, pages[i].box, sink.lines));
    }
    final chars = layout.fold<int>(
      0,
      (n, p) => n + p.lines.fold<int>(0, (m, l) => m + l.text.trim().length),
    );
    if (chars < 3) {
      throw const FormatException(
        'This PDF has no text to read: it is probably scanned. Only PDFs with '
        'a text layer can be read aloud.',
      );
    }
    _dropRunningLines(layout);
    final paragraphs = _paragraphs(layout);
    final info = file.info();
    var title = info.title.trim();
    if (title.isEmpty ||
        RegExp(
          r'\.(docx?|odt|pdf|rtf|pages|indd|tex)$',
          caseSensitive: false,
        ).hasMatch(title) ||
        title.startsWith('Microsoft Word')) {
      title = fallbackTitle;
    }
    final sections = _sections(
      paragraphs,
      file.outline(pages),
      title,
      pages.length,
    );
    if (sections.isEmpty) {
      throw const FormatException('This PDF has no readable text.');
    }
    return TextDocument(
      title: title,
      author: info.author.trim(),
      sections: sections,
    );
  }

  /// Lines at the top or bottom of the page that repeat across pages
  /// (digits aside), and lone page numbers there, are not read.
  static void _dropRunningLines(List<_PageLines> pages) {
    String key(_Line l) => l.text
        .replaceAll(RegExp(r'\d+'), '#')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    bool edge(_PageLines p, _Line l) {
      final h = p.box[3] - p.box[1];
      return l.y > p.box[3] - 0.12 * h || l.y < p.box[1] + 0.12 * h;
    }

    final seen = <String, Set<int>>{};
    for (final p in pages) {
      for (final l in p.lines) {
        if (edge(p, l)) (seen[key(l)] ??= {}).add(p.index);
      }
    }
    final repeated = pages.length >= 2
        ? {
            for (final e in seen.entries)
              if (e.value.length >= 2 && e.value.length >= pages.length * 0.4)
                e.key,
          }
        : const <String>{};
    final pageNumber = RegExp(
      r'^(page\s+|seite\s+|p\.\s*)?[-–—]?\s*([0-9]+|[ivxlcdm]+)\s*[-–—]?'
      r'(\s*(of|/|von)\s*[0-9]+)?$',
      caseSensitive: false,
    );
    for (final p in pages) {
      p.lines.removeWhere(
        (l) =>
            edge(p, l) &&
            (repeated.contains(key(l)) || pageNumber.hasMatch(l.text.trim())),
      );
    }
  }

  static List<_Paragraph> _paragraphs(List<_PageLines> pages) {
    // The body size is the size most text is set in.
    final weight = <double, int>{};
    for (final p in pages) {
      for (final l in p.lines) {
        final s = (l.size * 2).roundToDouble() / 2;
        weight[s] = (weight[s] ?? 0) + l.text.length;
      }
    }
    final body =
        weight.entries
            .fold<MapEntry<double, int>?>(
              null,
              (best, e) => best == null || e.value > best.value ? e : best,
            )
            ?.key ??
        10;
    bool big(_Line l) => l.size > body * 1.15;

    // Where line-end hyphenation is marked as such, a plain hyphen at the
    // end of a line is a real one (off-key) and stays.
    final marked = pages.any(
      (p) => p.lines.any(
        (l) => RegExp('[\u00AD\u2010]\$').hasMatch(l.text.trimRight()),
      ),
    );
    final out = <_Paragraph>[];
    _Paragraph? open;
    _Line? prev;
    double prevRight = 0, prevLeft = 0;
    for (final page in pages) {
      final lines = page.lines.where((l) => l.text.trim().isNotEmpty).toList();
      if (lines.isEmpty) continue;
      final bodyLines = lines.where((l) => !big(l)).toList();
      // Edges are per column: lines that start near this one.
      List<_Line> column(_Line l) {
        final near = [
          for (final o in bodyLines)
            if ((o.x - l.x).abs() <= body * 3) o,
        ];
        return near.length >= 3 ? near : const <_Line>[];
      }

      double leftOf(_Line l) => _mode([for (final o in column(l)) o.x]) ?? l.x;
      double rightOf(_Line l) {
        final ends = [for (final o in column(l)) o.end]..sort();
        // Too few lines to measure: assume margins as wide as the left one.
        if (ends.isEmpty) return page.box[2] - (l.x - page.box[0]);
        return ends[(ends.length * 0.9).floor().clamp(0, ends.length - 1)];
      }

      final gaps = <double>[];
      for (var i = 1; i < bodyLines.length; i++) {
        final d = bodyLines[i - 1].y - bodyLines[i].y;
        if (d > 0 && d < bodyLines[i].size * 3) gaps.add(d);
      }
      gaps.sort();
      final gap = gaps.isEmpty ? body * 1.2 : gaps[gaps.length ~/ 2];

      for (var i = 0; i < lines.length; i++) {
        final l = lines[i];
        final p = i == 0 ? null : lines[i - 1];
        var brk = open == null;
        if (!brk && prev != null) {
          final width = (prevRight - prevLeft).abs();
          final short =
              prev.end < prevRight - math.max(3 * body, 0.15 * width) &&
              RegExp(r'[.!?:;"”’»…)\]]$').hasMatch(prev.text.trimRight());
          if (big(l) != big(prev) ||
              (l.size - prev.size).abs() > math.max(l.size, prev.size) * 0.12) {
            brk = true;
          } else if (big(l) && p != null) {
            // A heading set over several lines stays one heading.
            final d = p.y - l.y;
            brk = d <= 0 || d > l.size * 1.8;
          } else if (short) {
            brk = true;
          } else if (p == null) {
            // First line of a page continues the last paragraph unless it
            // starts indented.
            brk = l.x > leftOf(l) + 0.8 * body && !big(l);
          } else {
            final d = p.y - l.y;
            if (d > gap * 1.4 && d < page.height) {
              brk = true;
            } else if (d > -l.size && l.x > p.x + 0.8 * body) {
              brk = true;
            }
          }
        }
        if (brk) {
          if (open != null) out.add(open);
          open = _Paragraph(page.index, l.y, l.text.trim(), heading: big(l));
        } else {
          open!.add(l.text.trim(), keepHyphen: marked);
        }
        prev = l;
        prevRight = rightOf(l);
        prevLeft = leftOf(l);
      }
    }
    if (open != null) out.add(open);
    return out;
  }

  static double? _mode(List<double> values) {
    if (values.isEmpty) return null;
    final count = <int, int>{};
    for (final v in values) {
      count[v.round()] = (count[v.round()] ?? 0) + 1;
    }
    final best = count.entries.reduce((a, b) => b.value > a.value ? b : a).key;
    return values.where((v) => v.round() == best).reduce(math.min);
  }

  static List<TextSection> _sections(
    List<_Paragraph> paragraphs,
    List<_Mark> outline,
    String title,
    int pageCount,
  ) {
    var marks = outline;
    if (marks.isEmpty && pageCount > 10) {
      marks = [
        for (var p = 0; p < pageCount; p += 10)
          (
            title: 'Pages ${p + 1}–${math.min(p + 10, pageCount)}',
            page: p,
            top: null,
          ),
      ];
    }
    String squash(String t) => t.replaceAll(RegExp(r'\s+'), '').toLowerCase();
    // Where each section starts, as a paragraph index, never going back.
    final starts = <({String title, int at})>[];
    var from = 0;
    for (final m in marks) {
      final key = squash(m.title);
      int? at;
      for (var i = from; i < paragraphs.length && key.isNotEmpty; i++) {
        final p = paragraphs[i];
        if (p.page > m.page + 1) break;
        if (p.page >= m.page && squash(p.text).startsWith(key)) {
          at = i;
          break;
        }
      }
      var name = m.title;
      if (at != null) {
        final text = paragraphs[at].text;
        // Some producers drop the spaces from outline titles.
        if (text.length <= 200 &&
            squash(text) == key &&
            ' '.allMatches(text).length > ' '.allMatches(name).length) {
          name = text;
        }
      } else {
        for (var i = from; i < paragraphs.length; i++) {
          final p = paragraphs[i];
          if (p.page > m.page ||
              (p.page == m.page && (m.top == null || p.y <= m.top! + 2))) {
            at = i;
            break;
          }
        }
      }
      if (at == null) continue;
      if (starts.isNotEmpty && starts.last.at == at) starts.removeLast();
      starts.add((title: name, at: at));
      from = at;
    }
    if (starts.isEmpty || starts.first.at > 0) {
      starts.insert(0, (title: title, at: 0));
    }
    final sections = <TextSection>[];
    for (var s = 0; s < starts.length; s++) {
      final end = s + 1 < starts.length ? starts[s + 1].at : paragraphs.length;
      final paras = [
        for (final p in paragraphs.sublist(starts[s].at, end))
          if (_tidy(p.text) case final String t when t.isNotEmpty)
            TextDocument.sentences(t),
      ];
      if (paras.isNotEmpty) {
        sections.add(TextSection(title: starts[s].title, paragraphs: paras));
      }
    }
    return sections;
  }

  static const _ligatures = {
    'ﬀ': 'ff',
    'ﬁ': 'fi',
    'ﬂ': 'fl',
    'ﬃ': 'ffi',
    'ﬄ': 'ffl',
    'ﬅ': 'st',
    'ﬆ': 'st',
  };

  static String _tidy(String text) => text
      .replaceAllMapped(RegExp('[ﬀ-ﬆ]'), (m) => _ligatures[m[0]] ?? m[0]!)
      .replaceAll(RegExp(r'[\u0000-\u0008\u000B-\u001F�﻿]'), '')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
}

typedef _Mark = ({String title, int page, double? top});

class _Paragraph {
  final int page;
  final double y;
  final bool heading;
  String text;
  _Paragraph(this.page, this.y, this.text, {this.heading = false});

  void add(String line, {bool keepHyphen = false}) {
    // A word broken at the line end is joined again.
    if (RegExp(r'\p{L}[-­‐]$', unicode: true).hasMatch(text) &&
        RegExp(r'^\p{Ll}', unicode: true).hasMatch(line)) {
      text = keepHyphen && text.endsWith('-')
          ? text + line
          : text.substring(0, text.length - 1) + line;
    } else {
      text = '$text $line';
    }
  }
}

class _PageLines {
  final int index;
  final List<double> box;
  final List<_Line> lines;
  _PageLines(this.index, this.box, this.lines);
  double get height => box[3] - box[1];
}

class _Line {
  String text;
  final double x, y, size;
  double end;
  _Line(this.text, this.x, this.y, this.end, this.size);
}

/// Collects glyph runs into lines, in the order they are drawn.
class _LineSink {
  final int page;
  final lines = <_Line>[];
  _Line? _cur;
  int chars = 0;
  _LineSink(this.page);

  void add(String text, double x, double y, double end, double size) {
    if (text.isEmpty) return;
    if ((chars += text.length) > 4000000) throw _TooMuch();
    size = size <= 0.01 ? 1 : size;
    final cur = _cur;
    if (cur != null &&
        (y - cur.y).abs() <= math.max(cur.size, size) * 0.5 &&
        x >= cur.end - math.max(cur.size, size) * 0.5) {
      final gap = x - cur.end;
      if (gap > math.min(cur.size, size) * 0.15 &&
          !cur.text.endsWith(' ') &&
          !text.startsWith(' ')) {
        cur.text += ' ';
      }
      cur.text += text;
      cur.end = math.max(cur.end, end);
      return;
    }
    finish();
    _cur = _Line(text, x, y, end, size);
  }

  void finish() {
    final cur = _cur;
    _cur = null;
    if (cur == null || cur.text.trim().isEmpty) return;
    // Fake bold draws the same text again a hair's breadth away.
    final last = lines.lastOrNull;
    if (last != null &&
        last.text == cur.text &&
        (last.y - cur.y).abs() < cur.size * 0.3 &&
        (last.x - cur.x).abs() < cur.size * 0.3) {
      return;
    }
    lines.add(cur);
  }
}

class _TooMuch implements Exception {}

// ---------------------------------------------------------------------------
// PDF objects

class _Name {
  final String v;
  const _Name(this.v);
  @override
  bool operator ==(Object other) => other is _Name && other.v == v;
  @override
  int get hashCode => v.hashCode;
  @override
  String toString() => '/$v';
}

class _Ref {
  final int n, g;
  const _Ref(this.n, this.g);
}

class _Str {
  final Uint8List b;
  const _Str(this.b);
}

class _Op {
  final String v;
  const _Op(this.v);
}

class _Stream {
  final Map<String, Object?> dict;
  final Uint8List raw;
  _Stream(this.dict, this.raw);
}

const _eof = _Op('');

class _Lexer {
  final Uint8List b;
  int i;
  _Lexer(this.b, [this.i = 0]);

  static bool ws(int c) =>
      c == 0 || c == 9 || c == 10 || c == 12 || c == 13 || c == 32;
  static bool delim(int c) =>
      c == 0x28 ||
      c == 0x29 ||
      c == 0x3C ||
      c == 0x3E ||
      c == 0x5B ||
      c == 0x5D ||
      c == 0x7B ||
      c == 0x7D ||
      c == 0x2F ||
      c == 0x25;

  void skip() {
    while (i < b.length) {
      final c = b[i];
      if (ws(c)) {
        i++;
      } else if (c == 0x25) {
        while (i < b.length && b[i] != 10 && b[i] != 13) {
          i++;
        }
      } else {
        break;
      }
    }
  }

  /// The next object, operator or closing token; [_eof] at the end.
  Object? next([int depth = 0]) {
    if (depth > 64) throw const FormatException('PDF nesting too deep.');
    skip();
    if (i >= b.length) return _eof;
    final c = b[i];
    if (c == 0x2F) return _name();
    if (c == 0x28) return _literal();
    if (c == 0x3C) {
      if (i + 1 < b.length && b[i + 1] == 0x3C) {
        i += 2;
        final dict = <String, Object?>{};
        while (true) {
          final k = next(depth + 1);
          if (k == _eof || (k is _Op && k.v == '>>')) break;
          if (k is _Name) {
            final v = next(depth + 1);
            if (v is _Op && v.v == '>>') break;
            dict[k.v] = v;
          }
        }
        return dict;
      }
      return _hex();
    }
    if (c == 0x3E) {
      i += (i + 1 < b.length && b[i + 1] == 0x3E) ? 2 : 1;
      return const _Op('>>');
    }
    if (c == 0x5B) {
      i++;
      final list = <Object?>[];
      while (true) {
        final v = next(depth + 1);
        if (v == _eof || (v is _Op && v.v == ']')) break;
        list.add(v);
      }
      return list;
    }
    if (c == 0x5D) {
      i++;
      return const _Op(']');
    }
    if ((c >= 0x30 && c <= 0x39) || c == 0x2B || c == 0x2D || c == 0x2E) {
      final n = _number();
      if (n is int && n >= 0) {
        // `n g R` is a reference.
        final save = i;
        skip();
        final s2 = i;
        while (i < b.length && b[i] >= 0x30 && b[i] <= 0x39) {
          i++;
        }
        if (i > s2 && i - s2 < 7) {
          final g = int.parse(latin1.decode(b.sublist(s2, i)));
          skip();
          if (i < b.length &&
              b[i] == 0x52 &&
              (i + 1 >= b.length || ws(b[i + 1]) || delim(b[i + 1]))) {
            i++;
            return _Ref(n, g);
          }
        }
        i = save;
      }
      return n;
    }
    final s = i;
    while (i < b.length && !ws(b[i]) && !delim(b[i])) {
      i++;
    }
    if (i == s) {
      i++;
      return _Op(String.fromCharCode(c));
    }
    final word = latin1.decode(b.sublist(s, i));
    return switch (word) {
      'true' => true,
      'false' => false,
      'null' => null,
      _ => _Op(word),
    };
  }

  num _number() {
    final s = i;
    i++;
    while (i < b.length &&
        ((b[i] >= 0x30 && b[i] <= 0x39) || b[i] == 0x2E || b[i] == 0x2D)) {
      i++;
    }
    final t = latin1.decode(b.sublist(s, i));
    return int.tryParse(t) ??
        double.tryParse(t) ??
        double.tryParse(t.replaceAll(RegExp(r'(?<=.)-'), '')) ??
        0;
  }

  _Name _name() {
    i++;
    final out = <int>[];
    while (i < b.length && !ws(b[i]) && !delim(b[i])) {
      if (b[i] == 0x23 && i + 2 < b.length) {
        final h = int.tryParse(
          latin1.decode(b.sublist(i + 1, i + 3)),
          radix: 16,
        );
        if (h != null) {
          out.add(h);
          i += 3;
          continue;
        }
      }
      out.add(b[i++]);
    }
    return _Name(latin1.decode(out));
  }

  _Str _literal() {
    i++;
    final out = BytesBuilder(copy: false);
    var depth = 1;
    while (i < b.length) {
      var c = b[i++];
      if (c == 0x5C && i < b.length) {
        c = b[i++];
        switch (c) {
          case 0x6E:
            out.addByte(10);
          case 0x72:
            out.addByte(13);
          case 0x74:
            out.addByte(9);
          case 0x62:
            out.addByte(8);
          case 0x66:
            out.addByte(12);
          case 0x0D:
            if (i < b.length && b[i] == 0x0A) i++;
          case 0x0A:
            break;
          default:
            if (c >= 0x30 && c <= 0x37) {
              var v = c - 0x30;
              for (var k = 0; k < 2 && i < b.length; k++) {
                if (b[i] < 0x30 || b[i] > 0x37) break;
                v = v * 8 + b[i++] - 0x30;
              }
              out.addByte(v & 0xFF);
            } else {
              out.addByte(c);
            }
        }
        continue;
      }
      if (c == 0x28) depth++;
      if (c == 0x29 && --depth == 0) break;
      out.addByte(c);
    }
    return _Str(out.takeBytes());
  }

  _Str _hex() {
    i++;
    final digits = <int>[];
    while (i < b.length && b[i] != 0x3E) {
      final c = b[i++];
      final v = c >= 0x30 && c <= 0x39
          ? c - 0x30
          : c >= 0x41 && c <= 0x46
          ? c - 0x37
          : c >= 0x61 && c <= 0x66
          ? c - 0x57
          : -1;
      if (v >= 0) digits.add(v);
    }
    i++;
    if (digits.length.isOdd) digits.add(0);
    return _Str(
      Uint8List.fromList([
        for (var k = 0; k < digits.length; k += 2)
          digits[k] * 16 + digits[k + 1],
      ]),
    );
  }
}

// ---------------------------------------------------------------------------
// The file

class _Page {
  final Map<String, Object?> dict;
  final Map<String, Object?> resources;
  final List<double> box;
  _Page(this.dict, this.resources, this.box);
}

class _PdfFile {
  final Uint8List b;
  late final String _text = latin1.decode(b);
  final _offsets = <int, int>{};
  final _cache = <int, Object?>{};
  Map<int, Object?>? _compressed;
  late final Map<String, Object?> trailer;
  final _fonts = <Object, _Font>{};
  final _pageIndex = <int, int>{};
  _PdfDecrypt? _decrypt;

  _PdfFile(this.b) {
    if (!_text.startsWith('%PDF') &&
        !_text.substring(0, math.min(1024, _text.length)).contains('%PDF')) {
      throw const FormatException('Not a PDF file.');
    }
    final re = RegExp(r'(?:^|[\r\n\s>])(\d{1,8})\s+(\d{1,5})\s+obj\b');
    for (final m in re.allMatches(_text)) {
      _offsets[int.parse(m[1]!)] = m.end;
    }
    trailer = _findTrailer();
    final encrypt = get(trailer['Encrypt']);
    if (encrypt is Map<String, Object?>) {
      final id = get(trailer['ID']);
      _decrypt = _PdfDecrypt.open(
        encrypt,
        id is List && id.isNotEmpty && get(id.first) is _Str
            ? (get(id.first)! as _Str).b
            : Uint8List(0),
      );
      final ref = trailer['Encrypt'];
      if (ref is _Ref) _cache[ref.n] = encrypt;
    }
  }

  Map<String, Object?> _findTrailer() {
    Map<String, Object?>? best;
    for (final m in RegExp(r'trailer\s*<<').allMatches(_text)) {
      final v = _Lexer(b, m.start + 7).next();
      if (v is Map<String, Object?> && v['Root'] != null) best = v;
    }
    for (final e
        in _offsets.entries.toList()..sort((a, c) => a.value - c.value)) {
      final head = _text.substring(
        e.value,
        math.min(_text.length, e.value + 400),
      );
      if (!head.contains('/XRef')) continue;
      final v = _parseAt(e.value, decrypt: false);
      if (v is _Stream && v.dict['Root'] != null) best = v.dict;
    }
    if (best != null) return best;
    for (final e in _offsets.entries) {
      final head = _text.substring(
        e.value,
        math.min(_text.length, e.value + 200),
      );
      if (!head.contains('/Catalog')) continue;
      return {'Root': _Ref(e.key, 0)};
    }
    throw const FormatException('This PDF is damaged: its catalog is missing.');
  }

  Object? _parseAt(int offset, {int? number, bool decrypt = true}) {
    final lx = _Lexer(b, offset);
    var v = lx.next();
    lx.skip();
    if (v is Map<String, Object?> &&
        lx.i + 6 <= b.length &&
        _text.startsWith('stream', lx.i)) {
      var start = lx.i + 6;
      if (start < b.length && b[start] == 13) start++;
      if (start < b.length && b[start] == 10) start++;
      final declared = _int(get(v['Length']));
      int end;
      if (declared != null &&
          declared >= 0 &&
          start + declared <= b.length &&
          _text
              .substring(
                start + declared,
                math.min(b.length, start + declared + 40),
              )
              .contains('endstream')) {
        end = start + declared;
      } else {
        end = _text.indexOf('endstream', start);
        if (end < 0) end = b.length;
        if (end > start && b[end - 1] == 10) end--;
        if (end > start && b[end - 1] == 13) end--;
      }
      var raw = Uint8List.sublistView(b, start, end);
      final d = _decrypt;
      if (decrypt &&
          d != null &&
          number != null &&
          _name(v['Type']) != 'XRef') {
        raw = d.bytes(raw, number, 0);
      }
      return _Stream(v, raw);
    }
    final d = _decrypt;
    if (decrypt && d != null && number != null) v = d.strings(v, number);
    return v;
  }

  Object? get(Object? o, [int depth = 0]) {
    if (o is! _Ref) return o;
    if (depth > 32) return null;
    if (_cache.containsKey(o.n)) return _cache[o.n];
    _cache[o.n] = null; // cycles resolve to null
    final off = _offsets[o.n];
    Object? v;
    if (off != null) {
      v = _parseAt(off, number: o.n);
    } else {
      v = (_compressed ??= _indexObjectStreams())[o.n];
    }
    if (v is _Ref) v = get(v, depth + 1);
    _cache[o.n] = v;
    return v;
  }

  Map<int, Object?> _indexObjectStreams() {
    final out = <int, Object?>{};
    for (final e in _offsets.entries) {
      final head = _text.substring(
        e.value,
        math.min(_text.length, e.value + 400),
      );
      if (!head.contains('/ObjStm')) continue;
      final s = get(_Ref(e.key, 0));
      if (s is! _Stream) continue;
      final data = decode(s);
      if (data == null) continue;
      final n = _int(s.dict['N']) ?? 0, first = _int(s.dict['First']) ?? 0;
      final lx = _Lexer(data);
      final pairs = <(int, int)>[];
      for (var k = 0; k < n; k++) {
        final num = lx.next(), off = lx.next();
        if (num is! int || off is! int) break;
        pairs.add((num, off));
      }
      for (final (num, off) in pairs) {
        if (_offsets.containsKey(num) || first + off >= data.length) continue;
        out[num] = _Lexer(data, first + off).next();
      }
    }
    return out;
  }

  static int? _int(Object? v) => v is num ? v.toInt() : null;
  static String? _name(Object? v) => v is _Name ? v.v : null;
  Map<String, Object?> dict(Object? v) {
    final r = get(v);
    if (r is Map<String, Object?>) return r;
    if (r is _Stream) return r.dict;
    return const {};
  }

  List<Object?> list(Object? v) {
    final r = get(v);
    return r is List ? r : const [];
  }

  List<double> numbers(Object? v) => [
    for (final x in list(v))
      if (get(x) case final num n) n.toDouble(),
  ];

  // -- pages ----------------------------------------------------------------

  List<_Page> pages() {
    final root = dict(trailer['Root']);
    final out = <_Page>[];
    final seen = <Object>{};
    void walk(
      Object? node,
      Map<String, Object?> resources,
      List<double> box,
      int depth,
    ) {
      if (depth > 64 || out.length > PdfText.maxPages) return;
      if (node is _Ref && !seen.add(node.n)) return;
      final d = dict(node);
      final res = d.containsKey('Resources') ? dict(d['Resources']) : resources;
      final mb = numbers(d['CropBox'] ?? d['MediaBox']);
      final b2 = mb.length == 4
          ? [
              math.min(mb[0], mb[2]),
              math.min(mb[1], mb[3]),
              math.max(mb[0], mb[2]),
              math.max(mb[1], mb[3]),
            ]
          : box;
      final kids = d['Kids'];
      if (kids != null && _name(d['Type']) != 'Page') {
        for (final k in list(kids)) {
          walk(k, res, b2, depth + 1);
        }
      } else if (d.isNotEmpty) {
        if (node is _Ref) _pageIndex[node.n] = out.length;
        out.add(_Page(d, res, b2));
      }
    }

    walk(root['Pages'], const {}, const [0, 0, 612, 792], 0);
    return out;
  }

  ({String title, String author}) info() {
    final d = dict(trailer['Info']);
    String text(Object? v) => switch (get(v)) {
      final _Str s => textString(s.b),
      _ => '',
    };
    return (title: text(d['Title']), author: text(d['Author']));
  }

  static String textString(Uint8List s) {
    if (s.length >= 2 && s[0] == 0xFE && s[1] == 0xFF) {
      final units = [
        for (var k = 2; k + 1 < s.length; k += 2) s[k] << 8 | s[k + 1],
      ];
      return String.fromCharCodes(units);
    }
    if (s.length >= 3 && s[0] == 0xEF && s[1] == 0xBB && s[2] == 0xBF) {
      return utf8.decode(s.sublist(3), allowMalformed: true);
    }
    return String.fromCharCodes([for (final c in s) _pdfDoc(c)]);
  }

  static int _pdfDoc(int c) {
    if (c >= 0x80 && c <= 0x9F) {
      return '•†‡…—–ƒ⁄‹›−‰„“”‘’‚™ﬁﬂŁŒŠŸŽıłœšž�'.codeUnitAt(c - 0x80);
    }
    return c;
  }

  /// Outline entries that point at a page, in order: the top level, or the
  /// level below a lone top entry (a book title over its chapters).
  List<_Mark> outline(List<_Page> pages) {
    final root = dict(trailer['Root']);
    final seen = <int>{};
    ({List<_Mark> items, Object? onlyChild}) level(Object? first) {
      final out = <_Mark>[];
      Object? item = first, child;
      var count = 0;
      while (item != null && out.length < 10000) {
        if (item is _Ref && !seen.add(item.n)) break;
        final d = dict(item);
        if (d.isEmpty) break;
        count++;
        child = d['First'];
        final dest = _dest(d['Dest'] ?? dict(d['A'])['D'], root);
        final title = switch (get(d['Title'])) {
          final _Str s => textString(
            s.b,
          ).replaceAll(RegExp(r'\s+'), ' ').trim(),
          _ => '',
        };
        if (dest != null && title.isNotEmpty) {
          out.add((title: title, page: dest.page, top: dest.top));
        }
        item = d['Next'];
      }
      return (items: out, onlyChild: count == 1 ? child : null);
    }

    var current = level(dict(root['Outlines'])['First']);
    for (var depth = 0; depth < 8; depth++) {
      final child = current.onlyChild;
      if (current.items.length > 1 || child == null) break;
      final below = level(child);
      if (below.items.isEmpty) break;
      current = (
        items: [...current.items, ...below.items],
        onlyChild: below.onlyChild,
      );
    }
    return current.items;
  }

  /// A destination's page and, for /XYZ and /FitH, the height it shows.
  ({int page, double? top})? _dest(Object? dest, Map<String, Object?> root) {
    var d = get(dest);
    if (d is _Name || d is _Str) {
      final key = d is _Name ? d.v : latin1.decode((d as _Str).b);
      d =
          get(dict(root['Dests'])[key]) ??
          _nameTree(dict(root['Names'])['Dests'], key, 0);
      if (d is Map<String, Object?>) d = get(d['D']);
    }
    if (d is! List || d.isEmpty) return null;
    final p = d.first;
    final page = p is _Ref ? _pageIndex[p.n] : (p is int ? p : null);
    if (page == null) return null;
    final kind = d.length > 1 ? _name(get(d[1])) : null;
    final at = switch (kind) {
      'XYZ' => 3,
      'FitH' || 'FitBH' => 2,
      _ => -1,
    };
    final top = at > 0 && at < d.length ? get(d[at]) : null;
    return (page: page, top: top is num ? top.toDouble() : null);
  }

  Object? _nameTree(Object? node, String key, int depth) {
    if (depth > 32) return null;
    final d = dict(node);
    final names = list(d['Names']);
    for (var k = 0; k + 1 < names.length; k += 2) {
      final n = get(names[k]);
      if (n is _Str && latin1.decode(n.b) == key) return get(names[k + 1]);
    }
    for (final kid in list(d['Kids'])) {
      final r = _nameTree(kid, key, depth + 1);
      if (r != null) return r;
    }
    return null;
  }

  // -- streams --------------------------------------------------------------

  Uint8List? decode(_Stream s) {
    var data = s.raw;
    final f = get(s.dict['Filter']);
    final filters = f is List ? [for (final x in f) _name(get(x))] : [_name(f)];
    final p = get(s.dict['DecodeParms'] ?? s.dict['DP']);
    final parms = p is List ? [for (final x in p) dict(x)] : [dict(p)];
    for (var k = 0; k < filters.length; k++) {
      final name = filters[k];
      if (name == null) continue;
      final parm = k < parms.length ? parms[k] : const <String, Object?>{};
      final Uint8List? next;
      switch (name) {
        case 'FlateDecode' || 'Fl':
          next = _inflate(data);
        case 'LZWDecode' || 'LZW':
          next = _lzw(data, (_int(parm['EarlyChange']) ?? 1) != 0);
        case 'ASCIIHexDecode' || 'AHx':
          next =
              _Lexer(Uint8List.fromList([0x3C, ...data, 0x3E])).next() is _Str
              ? (_Lexer(Uint8List.fromList([0x3C, ...data, 0x3E])).next()!
                        as _Str)
                    .b
              : null;
        case 'ASCII85Decode' || 'A85':
          next = _ascii85(data);
        case 'RunLengthDecode' || 'RL':
          next = _runLength(data);
        default:
          return null; // images and the like
      }
      if (next == null) return null;
      data = (_int(parm['Predictor']) ?? 1) >= 10
          ? _png(
              next,
              _int(parm['Columns']) ?? 1,
              (_int(parm['Colors']) ?? 1) *
                  ((_int(parm['BitsPerComponent']) ?? 8) + 7) ~/
                  8,
            )
          : next;
      if (data.length > 256 * 1024 * 1024) throw _TooMuch();
    }
    return data;
  }

  static Uint8List? _inflate(Uint8List data) {
    for (final raw in [false, true]) {
      try {
        final input = raw && data.length > 2 ? data.sublist(2) : data;
        return Uint8List.fromList(ZLibDecoder(raw: raw).convert(input));
      } on Object {
        // try the other framing
      }
    }
    // A truncated stream still yields what was complete.
    try {
      final out = BytesBuilder(copy: false);
      // Not closed: closing a truncated stream throws.
      // ignore: close_sinks
      final sink = ZLibDecoder(raw: true).startChunkedConversion(
        ByteConversionSink.withCallback((c) => out.add(c)),
      );
      for (var k = 2; k < data.length; k += 4096) {
        sink.add(data.sublist(k, math.min(data.length, k + 4096)));
      }
      return out.takeBytes();
    } on Object {
      return null;
    }
  }

  static Uint8List _png(Uint8List d, int columns, int bpp) {
    final row = columns * bpp;
    final out = BytesBuilder(copy: false);
    var prior = Uint8List(row);
    for (var k = 0; k + row < d.length + 1 && k < d.length; k += row + 1) {
      final type = d[k];
      final cur = Uint8List(row);
      for (var x = 0; x < row && k + 1 + x < d.length; x++) {
        final raw = d[k + 1 + x];
        final a = x >= bpp ? cur[x - bpp] : 0, up = prior[x];
        final c = x >= bpp ? prior[x - bpp] : 0;
        cur[x] =
            switch (type) {
              1 => raw + a,
              2 => raw + up,
              3 => raw + ((a + up) >> 1),
              4 => raw + _paeth(a, up, c),
              _ => raw,
            } &
            0xFF;
      }
      out.add(cur);
      prior = cur;
    }
    return out.takeBytes();
  }

  static int _paeth(int a, int b, int c) {
    final p = a + b - c,
        pa = (p - a).abs(),
        pb = (p - b).abs(),
        pc = (p - c).abs();
    return pa <= pb && pa <= pc ? a : (pb <= pc ? b : c);
  }

  static Uint8List? _lzw(Uint8List d, bool early) {
    final out = BytesBuilder(copy: false);
    var table = <List<int>>[
      for (var k = 0; k < 256; k++) [k],
      [],
      [],
    ];
    var width = 9, buf = 0, bits = 0;
    List<int>? prev;
    for (final byte in d) {
      buf = (buf << 8) | byte;
      bits += 8;
      while (bits >= width) {
        final code = (buf >> (bits - width)) & ((1 << width) - 1);
        bits -= width;
        if (code == 256) {
          table = table.sublist(0, 258);
          width = 9;
          prev = null;
          continue;
        }
        if (code == 257) return out.takeBytes();
        List<int> entry;
        if (code < table.length && (code < 256 || code > 257)) {
          entry = table[code];
        } else if (prev != null && code == table.length) {
          entry = [...prev, prev.first];
        } else {
          return out.takeBytes();
        }
        out.add(entry);
        if (prev != null) table.add([...prev, entry.first]);
        prev = entry;
        final limit = table.length + (early ? 1 : 0);
        if (limit >= (1 << width) && width < 12) width++;
      }
    }
    return out.takeBytes();
  }

  static Uint8List? _ascii85(Uint8List d) {
    final out = BytesBuilder(copy: false);
    final group = <int>[];
    for (var k = 0; k < d.length; k++) {
      final c = d[k];
      if (c == 0x7E) break;
      if (_Lexer.ws(c)) continue;
      if (c == 0x7A && group.isEmpty) {
        out.add([0, 0, 0, 0]);
        continue;
      }
      if (c < 0x21 || c > 0x75) return null;
      group.add(c - 0x21);
      if (group.length == 5) {
        var v = 0;
        for (final g in group) {
          v = v * 85 + g;
        }
        out.add([v >> 24 & 0xFF, v >> 16 & 0xFF, v >> 8 & 0xFF, v & 0xFF]);
        group.clear();
      }
    }
    if (group.isNotEmpty) {
      final n = group.length;
      while (group.length < 5) {
        group.add(84);
      }
      var v = 0;
      for (final g in group) {
        v = v * 85 + g;
      }
      out.add(
        [
          v >> 24 & 0xFF,
          v >> 16 & 0xFF,
          v >> 8 & 0xFF,
          v & 0xFF,
        ].sublist(0, n - 1),
      );
    }
    return out.takeBytes();
  }

  static Uint8List _runLength(Uint8List d) {
    final out = BytesBuilder(copy: false);
    var k = 0;
    while (k < d.length) {
      final n = d[k++];
      if (n == 128) break;
      if (n < 128) {
        out.add(d.sublist(k, math.min(d.length, k + n + 1)));
        k += n + 1;
      } else if (k < d.length) {
        out.add(List.filled(257 - n, d[k++]));
      }
    }
    return out.takeBytes();
  }

  // -- content --------------------------------------------------------------

  void runPage(_Page page, _LineSink sink) {
    final contents = get(page.dict['Contents']);
    final parts = contents is List
        ? [for (final c in contents) get(c)]
        : [contents];
    final all = BytesBuilder(copy: false);
    for (final c in parts) {
      if (c is! _Stream) continue;
      final data = decode(c);
      if (data == null) continue;
      all
        ..add(data)
        ..addByte(10);
    }
    _run(
      all.takeBytes(),
      page.resources,
      const [1, 0, 0, 1, 0, 0],
      sink,
      0,
      <int>{},
    );
  }

  static List<double> _mul(List<double> m, List<double> n) => [
    m[0] * n[0] + m[1] * n[2],
    m[0] * n[1] + m[1] * n[3],
    m[2] * n[0] + m[3] * n[2],
    m[2] * n[1] + m[3] * n[3],
    m[4] * n[0] + m[5] * n[2] + n[4],
    m[4] * n[1] + m[5] * n[3] + n[5],
  ];

  void _run(
    Uint8List data,
    Map<String, Object?> res,
    List<double> ctm0,
    _LineSink sink,
    int depth,
    Set<int> forms,
  ) {
    final lx = _Lexer(data);
    final ops = <Object?>[];
    var g = _GState(ctm0);
    final stack = <_GState>[];
    var tm = const <double>[1, 0, 0, 1, 0, 0], tlm = tm;
    final fontRes = dict(res['Font']);
    final xobjects = dict(res['XObject']);

    double n(int k) {
      final i = ops.length - k;
      if (i < 0) return 0;
      final v = ops[i];
      return v is num ? v.toDouble() : 0;
    }

    void td(double tx, double ty) {
      tlm = _mul([1, 0, 0, 1, tx, ty], tlm);
      tm = tlm;
    }

    void show(Uint8List bytes) {
      final font = g.font;
      if (font == null) return;
      for (final (code, text, w, single) in font.decode(bytes)) {
        final trm = _mul([
          g.size * g.scale,
          0,
          0,
          g.size,
          0,
          g.rise,
        ], _mul(tm, g.ctm));
        final tx =
            (w * g.size +
                g.charSpace +
                (single && code == 32 ? g.wordSpace : 0)) *
            g.scale;
        tm = _mul([1, 0, 0, 1, tx, 0], tm);
        final after = _mul([1, 0, 0, 1, 0, g.rise], _mul(tm, g.ctm));
        final size = math.sqrt(trm[2] * trm[2] + trm[3] * trm[3]);
        sink.add(text, trm[4], trm[5], after[4], size);
      }
    }

    while (true) {
      final t = lx.next();
      if (t == _eof) break;
      if (t is! _Op) {
        ops.add(t);
        if (ops.length > 10000) ops.clear();
        continue;
      }
      switch (t.v) {
        case 'q':
          stack.add(g.copy());
        case 'Q':
          if (stack.isNotEmpty) g = stack.removeLast();
        case 'cm':
          if (ops.length >= 6) {
            g.ctm = _mul([n(6), n(5), n(4), n(3), n(2), n(1)], g.ctm);
          }
        case 'BT':
          tm = tlm = const [1, 0, 0, 1, 0, 0];
        case 'ET':
          break;
        case 'Tc':
          g.charSpace = n(1);
        case 'Tw':
          g.wordSpace = n(1);
        case 'Tz':
          g.scale = n(1) / 100;
        case 'TL':
          g.leading = n(1);
        case 'Ts':
          g.rise = n(1);
        case 'Tf':
          if (ops.length >= 2 && ops[ops.length - 2] is _Name) {
            g.font = font(fontRes[(ops[ops.length - 2]! as _Name).v]);
          }
          g.size = n(1);
        case 'Td':
          td(n(2), n(1));
        case 'TD':
          g.leading = -n(1);
          td(n(2), n(1));
        case 'Tm':
          if (ops.length >= 6) {
            tm = tlm = [n(6), n(5), n(4), n(3), n(2), n(1)];
          }
        case 'T*':
          td(0, -g.leading);
        case 'Tj':
          if (ops.lastOrNull case final _Str s) show(s.b);
        case "'":
          td(0, -g.leading);
          if (ops.lastOrNull case final _Str s) show(s.b);
        case '"':
          if (ops.length >= 3) {
            g.wordSpace = n(3);
            g.charSpace = n(2);
          }
          td(0, -g.leading);
          if (ops.lastOrNull case final _Str s) show(s.b);
        case 'TJ':
          if (ops.lastOrNull case final List<Object?> parts) {
            for (final p in parts) {
              if (p is _Str) {
                show(p.b);
              } else if (p is num) {
                tm = _mul([1, 0, 0, 1, -p / 1000 * g.size * g.scale, 0], tm);
              }
            }
          }
        case 'Do':
          if (depth < 8 && ops.lastOrNull is _Name) {
            final ref = xobjects[(ops.last! as _Name).v];
            final x = get(ref);
            if (x is _Stream &&
                _name(x.dict['Subtype']) == 'Form' &&
                (ref is! _Ref || forms.add(ref.n))) {
              final data = decode(x);
              final m = numbers(x.dict['Matrix']);
              if (data != null) {
                _run(
                  data,
                  x.dict.containsKey('Resources')
                      ? dict(x.dict['Resources'])
                      : res,
                  m.length == 6 ? _mul(m, g.ctm) : g.ctm,
                  sink,
                  depth + 1,
                  forms,
                );
              }
              if (ref is _Ref) forms.remove(ref.n);
            }
          }
        case 'ID':
          // Inline image data: skip to the EI that ends it.
          var k = lx.i + 1;
          while (k + 2 < data.length &&
              !(_Lexer.ws(data[k - 1]) &&
                  data[k] == 0x45 &&
                  data[k + 1] == 0x49 &&
                  (k + 2 >= data.length || _Lexer.ws(data[k + 2])))) {
            k++;
          }
          lx.i = k + 2;
        default:
          break;
      }
      ops.clear();
    }
  }

  _Font? font(Object? ref) {
    if (ref == null) return null;
    final key = ref is _Ref ? ref.n : ref;
    return _fonts[key] ??= _Font.build(this, dict(ref));
  }
}

class _GState {
  List<double> ctm;
  _Font? font;
  double size = 1,
      charSpace = 0,
      wordSpace = 0,
      scale = 1,
      leading = 0,
      rise = 0;
  _GState(this.ctm);
  _GState copy() => _GState(ctm)
    ..font = font
    ..size = size
    ..charSpace = charSpace
    ..wordSpace = wordSpace
    ..scale = scale
    ..leading = leading
    ..rise = rise;
}

// ---------------------------------------------------------------------------
// Fonts

class _Font {
  bool multi = false;
  final ranges = <(int len, int lo, int hi)>[];
  final cmap = <int, String>{};
  List<String?>? simple;
  int firstChar = 0;
  List<double> widths = const [];
  final cidWidths = <int, double>{};
  double defaultWidth = 0.5, missing = 0, unit = 0.001;

  static _Font build(_PdfFile f, Map<String, Object?> d) {
    final font = _Font();
    final subtype = _PdfFile._name(d['Subtype']);
    if (subtype == 'Type0') {
      font.multi = true;
      final desc = f.dict(f.list(d['DescendantFonts']).firstOrNull);
      font.defaultWidth = (f.get(desc['DW']) as num? ?? 1000) / 1000;
      final w = f.list(desc['W']);
      for (var k = 0; k < w.length;) {
        final first = f.get(w[k]);
        final second = k + 1 < w.length ? f.get(w[k + 1]) : null;
        if (first is! num) break;
        if (second is List) {
          for (var j = 0; j < second.length; j++) {
            if (f.get(second[j]) case final num v) {
              font.cidWidths[first.toInt() + j] = v / 1000;
            }
          }
          k += 2;
        } else if (second is num && k + 2 < w.length) {
          final v = f.get(w[k + 2]);
          if (v is num && second - first < 65536) {
            for (var c = first.toInt(); c <= second.toInt(); c++) {
              font.cidWidths[c] = v / 1000;
            }
          }
          k += 3;
        } else {
          break;
        }
      }
    } else {
      font.firstChar = (f.get(d['FirstChar']) as num? ?? 0).toInt();
      font.widths = f.numbers(d['Widths']);
      font.missing =
          (f.get(f.dict(d['FontDescriptor'])['MissingWidth']) as num? ?? 0)
              .toDouble();
      if (subtype == 'Type3') {
        final m = f.numbers(d['FontMatrix']);
        if (m.isNotEmpty) font.unit = m.first;
      }
      font.simple = _simpleEncoding(f, d);
    }
    final tu = f.get(d['ToUnicode']);
    if (tu is _Stream) {
      final data = f.decode(tu);
      if (data != null) font._parseCMap(data);
    }
    return font;
  }

  static List<String?> _simpleEncoding(_PdfFile f, Map<String, Object?> d) {
    final enc = f.get(d['Encoding']);
    final base = _PdfFile._name(enc is Map ? f.get(enc['BaseEncoding']) : enc);
    final table = List<String?>.generate(256, (c) {
      if (c < 32 || c == 127) return null;
      if (c < 127) {
        if (base == null || base == 'StandardEncoding') {
          if (c == 39) return '’';
          if (c == 96) return '‘';
        }
        return String.fromCharCode(c);
      }
      if (base == 'MacRomanEncoding') return _macRoman[c - 128];
      if (c >= 0x80 && c <= 0x9F) return _winAnsi[c - 0x80];
      return String.fromCharCode(c);
    });
    if (enc is Map) {
      var code = 0;
      for (final v in f.list(enc['Differences'])) {
        final x = f.get(v);
        if (x is num) {
          code = x.toInt();
        } else if (x is _Name) {
          if (code >= 0 && code < 256) table[code] = glyph(x.v);
          code++;
        }
      }
    }
    return table;
  }

  void _parseCMap(Uint8List data) {
    final lx = _Lexer(data);
    final args = <Object?>[];
    while (true) {
      final t = lx.next();
      if (t == _eof) break;
      if (t is! _Op) {
        args.add(t);
        if (args.length > 300000) args.clear();
        continue;
      }
      switch (t.v) {
        case 'endcodespacerange':
          for (var k = 0; k + 1 < args.length; k += 2) {
            final lo = args[k], hi = args[k + 1];
            if (lo is _Str && hi is _Str && lo.b.isNotEmpty) {
              ranges.add((lo.b.length, _code(lo.b), _code(hi.b)));
            }
          }
        case 'endbfchar':
          for (var k = 0; k + 1 < args.length; k += 2) {
            final src = args[k], dst = args[k + 1];
            if (src is _Str && src.b.isNotEmpty) {
              final v = dst is _Str
                  ? _utf16(dst.b)
                  : dst is _Name
                  ? glyph(dst.v)
                  : null;
              if (v != null) cmap[_code(src.b)] = v;
            }
          }
        case 'endbfrange':
          for (var k = 0; k + 2 < args.length; k += 3) {
            final lo = args[k], hi = args[k + 1], dst = args[k + 2];
            if (lo is! _Str || hi is! _Str) continue;
            final a = _code(lo.b), z = _code(hi.b);
            if (z < a || z - a > 65535) continue;
            if (dst is _Str && dst.b.isNotEmpty) {
              final units = [
                for (var j = 0; j + 1 < dst.b.length; j += 2)
                  dst.b[j] << 8 | dst.b[j + 1],
              ];
              if (units.isEmpty) continue;
              for (var c = a; c <= z; c++) {
                final u = [...units];
                u[u.length - 1] += c - a;
                cmap[c] = String.fromCharCodes(u);
              }
            } else if (dst is List) {
              for (var c = a; c <= z && c - a < dst.length; c++) {
                final s = dst[c - a];
                if (s is _Str) cmap[c] = _utf16(s.b);
              }
            }
          }
        default:
          break;
      }
      args.clear();
    }
  }

  static int _code(Uint8List b) {
    var v = 0;
    for (final c in b.take(4)) {
      v = v << 8 | c;
    }
    return v;
  }

  static String _utf16(Uint8List b) {
    if (b.length == 1) return String.fromCharCode(b[0]);
    return String.fromCharCodes([
      for (var j = 0; j + 1 < b.length; j += 2) b[j] << 8 | b[j + 1],
    ]);
  }

  /// (code, text, width in text space units, whether it was one byte).
  Iterable<(int, String, double, bool)> decode(Uint8List bytes) sync* {
    var i = 0;
    while (i < bytes.length) {
      var len = multi ? 2 : 1;
      if (ranges.isNotEmpty) {
        for (var l = 1; l <= 4 && i + l <= bytes.length; l++) {
          final c = _code(Uint8List.sublistView(bytes, i, i + l));
          if (ranges.any((r) => r.$1 == l && c >= r.$2 && c <= r.$3)) {
            len = l;
            break;
          }
        }
      }
      if (i + len > bytes.length) len = bytes.length - i;
      final code = _code(Uint8List.sublistView(bytes, i, i + len));
      i += len;
      final text = cmap[code] ?? (multi ? null : simple?[code & 0xFF]) ?? '';
      final double w;
      if (multi) {
        w = cidWidths[code] ?? defaultWidth;
      } else if (widths.isEmpty) {
        w = text == ' ' ? 0.25 : 0.5;
      } else {
        final k = code - firstChar;
        w = (k >= 0 && k < widths.length ? widths[k] : missing) * unit;
      }
      yield (code, text, w, len == 1);
    }
  }

  static const _winAnsi =
      '€\u0081‚ƒ„…†‡ˆ‰Š‹Œ\u008DŽ\u008F\u0090‘’“”•–—˜™š›œ\u009DžŸ';
  static const _macRoman =
      'ÄÅÇÉÑÖÜáàâäãåçéèêëíìîïñóòôöõúùûü†°¢£§•¶ß®©™´¨≠ÆØ∞±≤≥¥µ∂∑∏π∫ªºΩæø'
      '¿¡¬√ƒ≈∆«»… ÀÃÕŒœ–—“”‘’÷◊ÿŸ⁄€‹›ﬁﬂ‡·‚„‰ÂÊÁËÈÍÎÏÌÓÔÒÚÛÙıˆ˜¯˘˙˚¸˝˛ˇ';

  static final Map<String, String> _glyphs = () {
    const ascii = [
      'space', 'exclam', 'quotedbl', 'numbersign', 'dollar', 'percent', //
      'ampersand', 'quotesingle', 'parenleft', 'parenright', 'asterisk',
      'plus', 'comma', 'hyphen', 'period', 'slash', 'zero', 'one', 'two',
      'three', 'four', 'five', 'six', 'seven', 'eight', 'nine', 'colon',
      'semicolon', 'less', 'equal', 'greater', 'question', 'at',
    ];
    const latin1 = [
      'nbspace', 'exclamdown', 'cent', 'sterling', 'currency', 'yen', //
      'brokenbar', 'section', 'dieresis', 'copyright', 'ordfeminine',
      'guillemotleft', 'logicalnot', 'sfthyphen', 'registered', 'macron',
      'degree', 'plusminus', 'twosuperior', 'threesuperior', 'acute', 'mu',
      'paragraph', 'periodcentered', 'cedilla', 'onesuperior',
      'ordmasculine', 'guillemotright', 'onequarter', 'onehalf',
      'threequarters', 'questiondown', 'Agrave', 'Aacute', 'Acircumflex',
      'Atilde', 'Adieresis', 'Aring', 'AE', 'Ccedilla', 'Egrave', 'Eacute',
      'Ecircumflex', 'Edieresis', 'Igrave', 'Iacute', 'Icircumflex',
      'Idieresis', 'Eth', 'Ntilde', 'Ograve', 'Oacute', 'Ocircumflex',
      'Otilde', 'Odieresis', 'multiply', 'Oslash', 'Ugrave', 'Uacute',
      'Ucircumflex', 'Udieresis', 'Yacute', 'Thorn', 'germandbls', 'agrave',
      'aacute', 'acircumflex', 'atilde', 'adieresis', 'aring', 'ae',
      'ccedilla', 'egrave', 'eacute', 'ecircumflex', 'edieresis', 'igrave',
      'iacute', 'icircumflex', 'idieresis', 'eth', 'ntilde', 'ograve',
      'oacute', 'ocircumflex', 'otilde', 'odieresis', 'divide', 'oslash',
      'ugrave', 'uacute', 'ucircumflex', 'udieresis', 'yacute', 'thorn',
      'ydieresis',
    ];
    final m = <String, String>{
      for (var k = 0; k < ascii.length; k++)
        ascii[k]: String.fromCharCode(32 + k),
      for (var k = 0; k < latin1.length; k++)
        latin1[k]: String.fromCharCode(0xA0 + k),
      'bracketleft': '[',
      'backslash': r'\',
      'bracketright': ']',
      'asciicircum': '^',
      'underscore': '_',
      'grave': '`',
      'braceleft': '{',
      'bar': '|',
      'braceright': '}',
      'asciitilde': '~',
      'quoteleft': '‘',
      'quoteright': '’',
      'quotedblleft': '“',
      'quotedblright': '”',
      'quotesinglbase': '‚',
      'quotedblbase': '„',
      'endash': '–',
      'emdash': '—',
      'bullet': '•',
      'ellipsis': '…',
      'dagger': '†',
      'daggerdbl': '‡',
      'Euro': '€',
      'trademark': '™',
      'fi': 'fi',
      'fl': 'fl',
      'ff': 'ff',
      'ffi': 'ffi',
      'ffl': 'ffl',
      'minus': '−',
      'OE': 'Œ',
      'oe': 'œ',
      'Scaron': 'Š',
      'scaron': 'š',
      'Zcaron': 'Ž',
      'zcaron': 'ž',
      'Ydieresis': 'Ÿ',
      'florin': 'ƒ',
      'perthousand': '‰',
      'guilsinglleft': '‹',
      'guilsinglright': '›',
      'circumflex': 'ˆ',
      'tilde': '˜',
      'dotlessi': 'ı',
      'Lslash': 'Ł',
      'lslash': 'ł',
      'space.alt': ' ',
      'hyphen.alt': '-',
      'uni00A0': ' ',
    };
    for (var c = 0x41; c <= 0x5A; c++) {
      m[String.fromCharCode(c)] = String.fromCharCode(c);
      m[String.fromCharCode(c + 32)] = String.fromCharCode(c + 32);
    }
    return m;
  }();

  static String? glyph(String name) {
    final known = _glyphs[name];
    if (known != null) return known;
    final base = name.split('.').first;
    if (base.contains('_')) {
      final parts = [for (final p in base.split('_')) glyph(p)];
      return parts.contains(null) ? null : parts.join();
    }
    if (_glyphs[base] case final String g) return g;
    final uni = RegExp(r'^uni((?:[0-9A-F]{4})+)$').firstMatch(base);
    if (uni != null) {
      final hex = uni[1]!;
      return String.fromCharCodes([
        for (var k = 0; k < hex.length; k += 4)
          int.parse(hex.substring(k, k + 4), radix: 16),
      ]);
    }
    final u = RegExp(r'^u([0-9A-F]{4,6})$').firstMatch(base);
    if (u != null) return String.fromCharCode(int.parse(u[1]!, radix: 16));
    return null;
  }
}

/// The standard security handler with an empty user password: PDFs that
/// only restrict printing or copying still open. A PDF that needs a password
/// to open is refused.
class _PdfDecrypt {
  final Uint8List key;
  final bool aes, identity;
  final int revision;
  _PdfDecrypt(
    this.key, {
    required this.aes,
    required this.revision,
    this.identity = false,
  });

  static const _pad = [
    0x28, 0xBF, 0x4E, 0x5E, 0x4E, 0x75, 0x8A, 0x41, 0x64, 0x00, 0x4E, 0x56, //
    0xFF, 0xFA, 0x01, 0x08, 0x2E, 0x2E, 0x00, 0xB6, 0xD0, 0x68, 0x3E, 0x80,
    0x2F, 0x0C, 0xA9, 0xFE, 0x64, 0x53, 0x69, 0x7A,
  ];

  static const _locked = FormatException(
    'This PDF needs a password to open. Remove the password first, then '
    'import it again.',
  );

  static _PdfDecrypt open(Map<String, Object?> enc, Uint8List id) {
    if (_PdfFile._name(enc['Filter']) != 'Standard') throw _locked;
    final v = (enc['V'] as num? ?? 0).toInt();
    final r = (enc['R'] as num? ?? 0).toInt();
    Uint8List bytesOf(Object? o) => o is _Str ? o.b : Uint8List(0);
    final o = bytesOf(enc['O']), u = bytesOf(enc['U']);
    final cf = enc['CF'] is Map ? enc['CF']! as Map : const {};
    final stmF = _PdfFile._name(enc['StmF']) ?? 'Identity';
    final filter = cf[stmF] is Map ? cf[stmF] as Map : const {};
    final cfm = _PdfFile._name(filter['CFM']);
    if (r >= 5) {
      if (u.length < 48) throw _locked;
      final hash = _hash6(Uint8List(0), u.sublist(32, 40), Uint8List(0), r);
      if (!_same(hash, u.sublist(0, 32))) throw _locked;
      final inter = _hash6(Uint8List(0), u.sublist(40, 48), Uint8List(0), r);
      final ue = bytesOf(enc['UE']);
      if (ue.length < 32) throw _locked;
      final fileKey = _aes(
        inter,
        Uint8List(16),
        ue.sublist(0, 32),
        encrypt: false,
      );
      return _PdfDecrypt(
        fileKey,
        aes: true,
        revision: r,
        identity: v >= 4 && stmF == 'Identity',
      );
    }
    final length = r == 2
        ? 5
        : ((enc['Length'] as num? ?? 40).toInt() ~/ 8).clamp(5, 16);
    final p = (enc['P'] as num? ?? 0).toInt();
    final input = <int>[
      ..._pad,
      ...o,
      p & 0xFF,
      p >> 8 & 0xFF,
      p >> 16 & 0xFF,
      p >> 24 & 0xFF,
      ...id,
      if (r >= 4 && enc['EncryptMetadata'] == false) ...[
        0xFF,
        0xFF,
        0xFF,
        0xFF,
      ],
    ];
    var key = Uint8List.fromList(md5.convert(input).bytes);
    if (r >= 3) {
      for (var k = 0; k < 50; k++) {
        key = Uint8List.fromList(md5.convert(key.sublist(0, length)).bytes);
      }
    }
    key = key.sublist(0, length);
    final bool ok;
    if (r == 2) {
      ok = _same(
        _rc4(key, Uint8List.fromList(_pad)),
        u.sublist(0, math.min(32, u.length)),
      );
    } else {
      var x = _rc4(
        key,
        Uint8List.fromList(md5.convert([..._pad, ...id]).bytes),
      );
      for (var k = 1; k <= 19; k++) {
        x = _rc4(Uint8List.fromList([for (final b in key) b ^ k]), x);
      }
      ok = u.length >= 16 && _same(x, u.sublist(0, 16));
    }
    if (!ok) throw _locked;
    return _PdfDecrypt(
      key,
      aes: v >= 4 && cfm == 'AESV2',
      revision: r,
      identity: v >= 4 && (stmF == 'Identity' || cfm == 'None'),
    );
  }

  static bool _same(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    for (var k = 0; k < a.length; k++) {
      if (a[k] != b[k]) return false;
    }
    return true;
  }

  /// Algorithm 2.B (revision 6); revision 5 is a single SHA-256.
  static Uint8List _hash6(
    Uint8List pw,
    Uint8List salt,
    Uint8List udata,
    int r,
  ) {
    var k = Uint8List.fromList(
      sha256.convert([...pw, ...salt, ...udata]).bytes,
    );
    if (r == 5) return k;
    for (var round = 0; ; round++) {
      final one = [...pw, ...k, ...udata];
      final k1 = Uint8List(one.length * 64);
      for (var j = 0; j < 64; j++) {
        k1.setRange(j * one.length, (j + 1) * one.length, one);
      }
      final e = _aes(k.sublist(0, 16), k.sublist(16, 32), k1, encrypt: true);
      final mod = e.sublist(0, 16).fold<int>(0, (n, b) => n + b) % 3;
      final h = switch (mod) {
        0 => sha256,
        1 => sha384,
        _ => sha512,
      };
      k = Uint8List.fromList(h.convert(e).bytes);
      if (round >= 63 && e.last <= round + 1 - 32) break;
    }
    return k.sublist(0, 32);
  }

  static Uint8List _aes(
    Uint8List key,
    Uint8List iv,
    Uint8List data, {
    required bool encrypt,
  }) {
    final c = CBCBlockCipher(AESEngine())
      ..init(encrypt, ParametersWithIV(KeyParameter(key), iv));
    final out = Uint8List(data.length - data.length % 16);
    for (var off = 0; off < out.length; off += 16) {
      c.processBlock(data, off, out, off);
    }
    return out;
  }

  static Uint8List _rc4(Uint8List key, Uint8List data) {
    final s = List<int>.generate(256, (k) => k);
    var j = 0;
    for (var i = 0; i < 256; i++) {
      j = (j + s[i] + key[i % key.length]) & 0xFF;
      final t = s[i];
      s[i] = s[j];
      s[j] = t;
    }
    final out = Uint8List(data.length);
    var i = 0;
    j = 0;
    for (var k = 0; k < data.length; k++) {
      i = (i + 1) & 0xFF;
      j = (j + s[i]) & 0xFF;
      final t = s[i];
      s[i] = s[j];
      s[j] = t;
      out[k] = data[k] ^ s[(s[i] + s[j]) & 0xFF];
    }
    return out;
  }

  Uint8List bytes(Uint8List data, int num, int gen) {
    if (identity) return data;
    Uint8List k = key;
    if (revision < 5) {
      k = Uint8List.fromList(
        md5.convert([
          ...key,
          num & 0xFF,
          num >> 8 & 0xFF,
          num >> 16 & 0xFF,
          gen & 0xFF,
          gen >> 8 & 0xFF,
          if (aes) ...[0x73, 0x41, 0x6C, 0x54],
        ]).bytes,
      ).sublist(0, math.min(key.length + 5, 16));
    }
    if (!aes) return _rc4(k, data);
    if (data.length < 32) return Uint8List(0);
    final plain = _aes(
      k,
      data.sublist(0, 16),
      data.sublist(16),
      encrypt: false,
    );
    final pad = plain.isEmpty ? 0 : plain.last;
    return pad >= 1 && pad <= 16 && pad <= plain.length
        ? plain.sublist(0, plain.length - pad)
        : plain;
  }

  Object? strings(Object? v, int num) {
    if (v is _Str) return _Str(bytes(v.b, num, 0));
    if (v is List) return [for (final x in v) strings(x, num)];
    if (v is Map<String, Object?>) {
      return {for (final e in v.entries) e.key: strings(e.value, num)};
    }
    return v;
  }
}
