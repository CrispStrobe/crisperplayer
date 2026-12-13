import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:xml/xml.dart';

/// A text prepared for reading aloud (CP-10): sections (EPUB spine items or
/// one plain-text section), each a list of paragraphs, each a list of
/// sentences. A place in it is (section, paragraph, sentence), independent
/// of the voice and speed used to read it.
class TextDocument {
  final String title;
  final String author;
  final List<TextSection> sections;
  const TextDocument({
    required this.title,
    required this.author,
    required this.sections,
  });

  Map<String, Object?> toJson() => {
    'title': title,
    'author': author,
    'sections': [for (final s in sections) s.toJson()],
  };

  factory TextDocument.fromJson(Map<String, dynamic> json) => TextDocument(
    title: json['title'] as String,
    author: json['author'] as String,
    sections: [
      for (final s in json['sections'] as List)
        TextSection.fromJson((s as Map).cast<String, dynamic>()),
    ],
  );

  /// Reads a DRM-free EPUB (2 or 3) in spine order.
  static TextDocument epub(List<int> bytes, {String fallbackTitle = 'Book'}) {
    final zip = ZipReader(bytes);
    final container = XmlDocument.parse(
      utf8.decode(zip.read('META-INF/container.xml')),
    );
    final rootPath = container
        .findAllElements('rootfile')
        .map((e) => e.getAttribute('full-path'))
        .whereType<String>()
        .firstOrNull;
    if (rootPath == null) throw const FormatException('Not an EPUB book.');
    if (zip.names.contains('META-INF/encryption.xml') ||
        zip.names.contains('META-INF/rights.xml')) {
      throw const FormatException(
        'This EPUB is protected (DRM) and cannot be read aloud.',
      );
    }
    final opf = XmlDocument.parse(utf8.decode(zip.read(rootPath)));
    final base = rootPath.contains('/')
        ? rootPath.substring(0, rootPath.lastIndexOf('/') + 1)
        : '';
    String meta(String name) =>
        opf
            .findAllElements(name, namespace: '*')
            .map((e) => e.innerText.trim())
            .where((t) => t.isNotEmpty)
            .firstOrNull ??
        '';
    final manifest = {
      for (final item in opf.findAllElements('item', namespace: '*'))
        if (item.getAttribute('id') case final String id) id: item,
    };
    final sections = <TextSection>[];
    for (final ref in opf.findAllElements('itemref', namespace: '*')) {
      if (ref.getAttribute('linear') == 'no') continue;
      final item = manifest[ref.getAttribute('idref')];
      final href = item?.getAttribute('href');
      final type = item?.getAttribute('media-type') ?? '';
      if (href == null || !type.contains('html')) continue;
      final path = _normalize(base + Uri.decodeFull(href.split('#').first));
      if (!zip.names.contains(path)) continue;
      final section = _section(
        utf8.decode(zip.read(path), allowMalformed: true),
        sections.length + 1,
      );
      if (section.paragraphs.isNotEmpty) sections.add(section);
    }
    if (sections.isEmpty) {
      throw const FormatException('This EPUB has no readable text.');
    }
    final title = meta('title');
    return TextDocument(
      title: title.isEmpty ? fallbackTitle : title,
      author: meta('creator'),
      sections: sections,
    );
  }

  /// Reads plain text: paragraphs are separated by blank lines.
  static TextDocument plain(String text, {required String title}) {
    final paragraphs = [
      for (final block
          in text.replaceAll('\r\n', '\n').split(RegExp(r'\n\s*\n')))
        if (_clean(block) case final String clean when clean.isNotEmpty)
          sentences(clean),
    ];
    if (paragraphs.isEmpty) throw const FormatException('The text is empty.');
    return TextDocument(
      title: title,
      author: '',
      sections: [TextSection(title: title, paragraphs: paragraphs)],
    );
  }

  static String _normalize(String path) {
    final out = <String>[];
    for (final part in path.split('/')) {
      if (part == '..') {
        if (out.isNotEmpty) out.removeLast();
      } else if (part.isNotEmpty && part != '.') {
        out.add(part);
      }
    }
    return out.join('/');
  }

  static String _clean(String text) =>
      text.replaceAll(RegExp(r'\s+'), ' ').trim();

  static const _blocks = {
    'p',
    'h1',
    'h2',
    'h3',
    'h4',
    'h5',
    'h6',
    'li',
    'blockquote',
    'dd',
    'dt',
    'pre',
    'figcaption',
    'td',
    'th',
  };

  static TextSection _section(String xhtml, int number) {
    XmlDocument document;
    try {
      document = XmlDocument.parse(xhtml);
    } on XmlException {
      // Not well-formed: fall back to stripping tags.
      final text = xhtml
          .replaceAll(
            RegExp(r'<(script|style)[^>]*>.*?</\1>', dotAll: true),
            ' ',
          )
          .replaceAll(
            RegExp(r'</(p|div|h[1-6]|li)>', caseSensitive: false),
            '\n\n',
          )
          .replaceAll(RegExp(r'<[^>]+>'), ' ');
      final plain = TextDocument.plain(
        _entities(text),
        title: 'Section $number',
      );
      return plain.sections.single;
    }
    final paragraphs = <List<String>>[];
    String? heading;
    void walk(XmlElement element) {
      final name = element.localName.toLowerCase();
      if (name == 'script' || name == 'style' || name == 'head') return;
      if (_blocks.contains(name)) {
        final text = _clean(element.innerText);
        if (text.isEmpty) return;
        if (heading == null && RegExp(r'^h[1-3]$').hasMatch(name)) {
          heading = text;
        }
        paragraphs.add(sentences(text));
        return;
      }
      for (final child in element.childElements) {
        walk(child);
      }
    }

    walk(document.rootElement);
    return TextSection(
      title: heading ?? 'Section $number',
      paragraphs: paragraphs,
    );
  }

  static String _entities(String text) => text
      .replaceAll('&nbsp;', ' ')
      .replaceAll('&amp;', '&')
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>')
      .replaceAll('&quot;', '"')
      .replaceAll('&#39;', "'");

  /// Splits a paragraph after sentence-ending punctuation followed by a
  /// space and a capital, digit or opening quote.
  static List<String> sentences(String paragraph) {
    final parts = paragraph.split(
      RegExp(r'(?<=[.!?…]["”’)\]]?)\s+(?=["“‘(\[]?[A-ZÀ-ÖØ-Þ0-9])'),
    );
    return [
      for (final p in parts)
        if (p.trim().isNotEmpty) p.trim(),
    ];
  }
}

class TextSection {
  final String title;
  final List<List<String>> paragraphs;
  const TextSection({required this.title, required this.paragraphs});

  Map<String, Object?> toJson() => {'title': title, 'paragraphs': paragraphs};

  factory TextSection.fromJson(Map<String, dynamic> json) => TextSection(
    title: json['title'] as String,
    paragraphs: [
      for (final p in json['paragraphs'] as List) (p as List).cast<String>(),
    ],
  );
}

/// A place in a [TextDocument].
class TextPosition {
  final int section, paragraph, sentence;
  const TextPosition(this.section, this.paragraph, this.sentence);
  static const start = TextPosition(0, 0, 0);

  Map<String, int> toJson() => {
    'section': section,
    'paragraph': paragraph,
    'sentence': sentence,
  };

  factory TextPosition.fromJson(Map<String, dynamic> json) => TextPosition(
    json['section'] as int,
    json['paragraph'] as int,
    json['sentence'] as int,
  );

  /// This place if it exists in [document], else the nearest earlier one.
  TextPosition within(TextDocument document) {
    final s = section.clamp(0, document.sections.length - 1);
    final paragraphs = document.sections[s].paragraphs;
    final p = s == section ? paragraph.clamp(0, paragraphs.length - 1) : 0;
    final n = p == paragraph && s == section
        ? sentence.clamp(0, paragraphs[p].length - 1)
        : 0;
    return TextPosition(s, p, n);
  }

  @override
  bool operator ==(Object other) =>
      other is TextPosition &&
      other.section == section &&
      other.paragraph == paragraph &&
      other.sentence == sentence;
  @override
  int get hashCode => Object.hash(section, paragraph, sentence);
  @override
  String toString() => '($section, $paragraph, $sentence)';
}

/// A minimal read-only ZIP reader (stored and deflated entries), enough for
/// EPUB containers, with limits against oversized or malformed archives.
class ZipReader {
  static const maxEntry = 64 * 1024 * 1024;
  final Uint8List _bytes;
  final Map<String, ({int method, int size, int compressed, int offset})>
  _entries = {};

  ZipReader(List<int> bytes) : _bytes = Uint8List.fromList(bytes) {
    final data = ByteData.sublistView(_bytes);
    var end = -1;
    for (
      var i = _bytes.length - 22;
      i >= 0 && i >= _bytes.length - 65557;
      i--
    ) {
      if (data.getUint32(i, Endian.little) == 0x06054b50) {
        end = i;
        break;
      }
    }
    if (end < 0) throw const FormatException('Not a ZIP archive.');
    final count = data.getUint16(end + 10, Endian.little);
    var at = data.getUint32(end + 16, Endian.little);
    if (count > 20000) throw const FormatException('Too many ZIP entries.');
    for (var i = 0; i < count; i++) {
      if (at + 46 > _bytes.length ||
          data.getUint32(at, Endian.little) != 0x02014b50) {
        throw const FormatException('Damaged ZIP directory.');
      }
      final method = data.getUint16(at + 10, Endian.little);
      final compressed = data.getUint32(at + 20, Endian.little);
      final size = data.getUint32(at + 24, Endian.little);
      final nameLength = data.getUint16(at + 28, Endian.little);
      final extra = data.getUint16(at + 30, Endian.little);
      final comment = data.getUint16(at + 32, Endian.little);
      final offset = data.getUint32(at + 42, Endian.little);
      final name = utf8.decode(
        _bytes.sublist(at + 46, at + 46 + nameLength),
        allowMalformed: true,
      );
      _entries[name] = (
        method: method,
        size: size,
        compressed: compressed,
        offset: offset,
      );
      at += 46 + nameLength + extra + comment;
    }
  }

  Iterable<String> get names => _entries.keys;

  List<int> read(String name) {
    final entry = _entries[name];
    if (entry == null) throw FormatException('Missing $name in the archive.');
    if (entry.size > maxEntry) throw const FormatException('Entry too large.');
    final data = ByteData.sublistView(_bytes);
    final at = entry.offset;
    if (at + 30 > _bytes.length ||
        data.getUint32(at, Endian.little) != 0x04034b50) {
      throw const FormatException('Damaged ZIP entry.');
    }
    final start =
        at +
        30 +
        data.getUint16(at + 26, Endian.little) +
        data.getUint16(at + 28, Endian.little);
    if (start + entry.compressed > _bytes.length) {
      throw const FormatException('Truncated ZIP entry.');
    }
    final raw = _bytes.sublist(start, start + entry.compressed);
    return switch (entry.method) {
      0 => raw,
      8 => ZLibDecoder(raw: true).convert(raw),
      _ => throw const FormatException('Unsupported ZIP compression.'),
    };
  }
}
