// Expected paragraphs are long prose split over lines.
// ignore_for_file: no_adjacent_strings_in_list

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crisperplayer/services/read_aloud/pdf_text.dart';
import 'package:crisperplayer/services/read_aloud/read_aloud_service.dart';
import 'package:flutter_test/flutter_test.dart';

import 'read_aloud_test.dart' show FakeEngine;

/// A PDF from object bodies; object 1 is the catalog.
Uint8List build(List<String> objects, {String trailer = ''}) {
  final b = StringBuffer('%PDF-1.4\n%âãÏÓ\n');
  final offsets = <int>[];
  for (var i = 0; i < objects.length; i++) {
    offsets.add(b.length);
    b.write('${i + 1} 0 obj\n${objects[i]}\nendobj\n');
  }
  final x = b.length;
  b.write('xref\n0 ${objects.length + 1}\n0000000000 65535 f \n');
  for (final o in offsets) {
    b.write('${o.toString().padLeft(10, '0')} 00000 n \n');
  }
  b.write(
    'trailer\n<< /Size ${objects.length + 1} /Root 1 0 R $trailer>>\n'
    'startxref\n$x\n%%EOF\n',
  );
  return Uint8List.fromList(latin1.encode(b.toString()));
}

String stream(String dict, List<int> data) =>
    '<< $dict /Length ${data.length} >>\nstream\n${latin1.decode(data)}\nendstream';

const helvetica =
    '<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica /Encoding '
    '<< /BaseEncoding /WinAnsiEncoding /Differences [39 /quoteright 1 /f_i] >> >>';

/// Pages with the given content streams, sharing font F1 (object 3).
Uint8List pages(
  List<List<int>> contents, {
  String filter = '',
  List<String> extra = const [],
  String resources = '',
  String trailer = '',
  String catalog = '',
}) {
  final n = contents.length;
  final kids = [for (var i = 0; i < n; i++) '${4 + 2 * i} 0 R'].join(' ');
  return build([
    '<< /Type /Catalog /Pages 2 0 R $catalog>>',
    '<< /Type /Pages /Kids [$kids] /Count $n /MediaBox [0 0 595 842] >>',
    helvetica,
    for (var i = 0; i < n; i++) ...[
      '<< /Type /Page /Parent 2 0 R /Contents ${5 + 2 * i} 0 R '
          '/Resources << /Font << /F1 3 0 R >> $resources>> >>',
      stream(filter, contents[i]),
    ],
    ...extra,
  ], trailer: trailer);
}

List<int> text(String s) => latin1.encode(s);

List<String> paragraphs(TextDocument d) => [
  for (final s in d.sections)
    for (final p in s.paragraphs) p.join(' '),
];

const story = [
  (
    'The Lighthouse Keeper',
    [
      'The Lighthouse Keeper',
      'Every evening the keeper climbed the hundred and twelve steps to the '
          'lamp room. He counted them aloud, though he had long since stopped '
          'needing to. The office below kept the logbook, the fluffy blanket '
          'and a kettle that whistled off-key.',
      'Ships passed in the night without knowing his name. That was the '
          'point, he said: a light that is noticed has already failed. Größere '
          'Schiffe grüßten trotzdem mit dem Horn, und die Möwen antworteten.',
      'In the winter of the long storm the supply boat did not come for three '
          'weeks. He rationed the oil, then the candles, then the matches, and '
          'he wrote every decision into the logbook in a small, careful hand, '
          'because a record that nobody reads is still a promise kept to '
          'oneself. When the boat finally rounded the point, the pilot found '
          'him asleep at the table, the lamp still turning above him and the '
          'last page of the logbook filled to the margin with numbers that '
          'added up exactly.',
      'Nobody asked him to keep the numbers. Nobody checked them either. He '
          'kept them anyway, and that, his daughter said years later, was the '
          'whole of him in a single habit. The extraordinarily '
          'uncharacteristically long words test hyphenation at the end of a '
          'justified line here.',
      'The stairs were painted twice in his time there: once white, once a '
          'grey he never liked.',
    ],
  ),
  (
    'The Second Keeper',
    [
      'The Second Keeper',
      'She arrived in spring with two suitcases and a radio. The first thing '
          'she changed was the kettle; the second was nothing at all for a '
          'very long time.',
      '“Why the numbers?” she asked the pilot, who shrugged. The answer, when '
          'she found it, was in the margin of the very first page.',
    ],
  ),
  (
    'Afterword',
    [
      'Afterword',
      'The lighthouse is automatic now. Its logbook sits in a museum, open at '
          'a page about the long storm.',
    ],
  ),
];

TextDocument fixture(String name) => PdfText.read(
  File('test/fixtures/pdf/$name').readAsBytesSync(),
  fallbackTitle: name,
);

void main() {
  group('real producers', () {
    for (final name in [
      'chromium.pdf',
      'chromium-two-columns.pdf',
      'libreoffice.pdf',
      'object-streams.pdf',
      'encrypted-rc4-40.pdf',
      'encrypted-aes-128.pdf',
      'encrypted-aes-256.pdf',
    ]) {
      test('$name reads as the story, by chapter, without running heads', () {
        final d = fixture(name);
        expect(d.title, 'The Lighthouse Keeper');
        expect(
          [for (final s in d.sections) s.title],
          [for (final s in story) s.$1],
        );
        for (var i = 0; i < story.length; i++) {
          expect(
            [for (final p in d.sections[i].paragraphs) p.join(' ')],
            story[i].$2,
            reason: '$name, ${story[i].$1}',
          );
        }
      });
    }

    test('sentences are split for the reader', () {
      final first = fixture('chromium.pdf').sections.first.paragraphs[1];
      expect(first, [
        'Every evening the keeper climbed the hundred and twelve steps to the '
            'lamp room.',
        'He counted them aloud, though he had long since stopped needing to.',
        'The office below kept the logbook, the fluffy blanket and a kettle '
            'that whistled off-key.',
      ]);
    });

    test('a PDF that needs a password is refused, saying so', () {
      expect(
        () => fixture('password.pdf'),
        throwsA(
          isA<FormatException>().having(
            (e) => e.message,
            'message',
            contains('needs a password'),
          ),
        ),
      );
    });
  });

  test('simple fonts: encodings, glyph names, TJ gaps, T*, inline images and '
      'form XObjects', () {
    final form = text('BT /F1 12 Tf 72 560 Td (From a form.) Tj ET');
    final d = pages(
      [
        text(
          'BT /F1 12 Tf 14 TL 72 700 Td (Don\'t stop) Tj T* '
          '[(the) -600 (music.)] TJ ET\n'
          'q 10 0 0 10 0 0 cm BI /W 3 /H 1 /CS /G /BPC 8 ID (EI EI Q\n'
          'BT /F1 12 Tf 72 640 Td (A \\001ne caf\\351 costs \\200 5.) Tj ET\n'
          '/X1 Do',
        ),
      ],
      resources: '/XObject << /X1 6 0 R >> ',
      extra: [
        stream(
          '/Type /XObject /Subtype /Form /BBox [0 0 595 842] '
          '/Resources << /Font << /F1 3 0 R >> >>',
          form,
        ),
      ],
    );
    expect(paragraphs(PdfText.read(d)), [
      'Don’t stop the music.',
      'A fine café costs € 5.',
      'From a form.',
    ]);
  });

  test('Flate, ASCIIHex, ASCII85 and LZW content all decode', () {
    const line = 'BT /F1 12 Tf 72 700 Td (Same words.) Tj ET';
    final raw = text(line);
    final flate = ZLibEncoder().convert(raw);
    final hex = text(
      '${flate.map((b) => b.toRadixString(16).padLeft(2, '0')).join()}>',
    );
    for (final (filter, data) in [
      ('/Filter /FlateDecode', flate),
      ('/Filter [/ASCIIHexDecode /FlateDecode]', hex),
      ('/Filter /ASCII85Decode', ascii85(raw)),
      ('/Filter /LZWDecode', lzw(raw)),
    ]) {
      expect(paragraphs(PdfText.read(pages([data], filter: filter))), [
        'Same words.',
      ], reason: filter);
    }
  });

  test('running heads and page numbers go; long PDFs get page sections', () {
    final d = PdfText.read(
      pages([
        for (var n = 1; n <= 12; n++)
          text(
            'BT /F1 9 Tf 250 810 Td (Annual Report) Tj ET '
            'BT /F1 12 Tf 72 700 Td (This is page $n.) Tj ET '
            'BT /F1 9 Tf 270 30 Td (Page $n of 12) Tj ET',
          ),
      ]),
      fallbackTitle: 'Report',
    );
    expect(d.title, 'Report');
    expect(
      [for (final s in d.sections) s.title],
      ['Pages 1–10', 'Pages 11–12'],
    );
    expect(paragraphs(d), [for (var n = 1; n <= 12; n++) 'This is page $n.']);
  });

  test('an outline names the sections', () {
    final d = PdfText.read(
      pages(
        [
          text('BT /F1 12 Tf 72 700 Td (Opening words here.) Tj ET'),
          text('BT /F1 12 Tf 72 700 Td (Middle words here.) Tj ET'),
          text('BT /F1 12 Tf 72 700 Td (Closing words here.) Tj ET'),
        ],
        catalog: '/Outlines 10 0 R ',
        trailer: '/Info 13 0 R ',
        extra: [
          '<< /Type /Outlines /First 11 0 R /Last 12 0 R /Count 2 >>',
          '<< /Title (Part One) /Parent 10 0 R /Next 12 0 R /Dest [4 0 R /XYZ 0 842 0] >>',
          '<< /Title <FEFF0050006100720074002000540077006F> /Parent 10 0 R '
              '/Prev 11 0 R /A << /S /GoTo /D [6 0 R /Fit] >> >>',
          '<< /Title (Field Notes) /Author (A. Writer) >>',
        ],
      ),
      fallbackTitle: 'file',
    );
    expect(d.title, 'Field Notes');
    expect(d.author, 'A. Writer');
    expect([for (final s in d.sections) s.title], ['Part One', 'Part Two']);
    expect([for (final s in d.sections) s.paragraphs.length], [1, 2]);
  });

  test('scanned pages, broken pages and non-PDFs', () {
    expect(
      () => PdfText.read(pages([text('q 595 0 0 842 0 0 cm /Im1 Do Q')])),
      throwsA(
        isA<FormatException>().having(
          (e) => e.message,
          'message',
          contains('scanned'),
        ),
      ),
    );
    // A page whose stream cannot be decoded loses its text, not the book.
    final d = PdfText.read(
      pages([
        text('not zlib at all'),
        ZLibEncoder().convert(
          text('BT /F1 12 Tf 72 700 Td (The second page still reads.) Tj ET'),
        ),
      ], filter: '/Filter /FlateDecode'),
    );
    expect(paragraphs(d), ['The second page still reads.']);
    expect(
      () => PdfText.read(utf8.encode('<html>not a pdf</html>')),
      throwsFormatException,
    );
  });

  test('importing a PDF reads it aloud from the start', () async {
    final dir = await Directory.systemTemp.createTemp('pdf_import_');
    addTearDown(() => dir.delete(recursive: true));
    final file = await File(
      'test/fixtures/pdf/chromium.pdf',
    ).copy('${dir.path}/keeper.pdf');
    final engine = FakeEngine();
    final service = ReadAloudService(
      storageDirectory: () async => dir,
      engine: engine,
    );
    final id = await service.import(file);
    await service.open(id);
    expect(service.current!.document.title, 'The Lighthouse Keeper');
    expect(service.current!.document.sections, hasLength(3));
    engine.autoFinish = false;
    final playing = service.play();
    await Future<void>.delayed(Duration.zero);
    expect(engine.spoken.single.$1, 'The Lighthouse Keeper');
    await service.stop();
    await playing;
  });
}

List<int> ascii85(List<int> data) {
  final out = StringBuffer();
  for (var i = 0; i < data.length; i += 4) {
    final chunk = [...data.skip(i).take(4)];
    final n = chunk.length;
    while (chunk.length < 4) {
      chunk.add(0);
    }
    var v = (chunk[0] << 24) | (chunk[1] << 16) | (chunk[2] << 8) | chunk[3];
    final digits = List.filled(5, 0);
    for (var k = 4; k >= 0; k--) {
      digits[k] = v % 85;
      v ~/= 85;
    }
    out.write(String.fromCharCodes(digits.take(n + 1).map((d) => d + 33)));
  }
  return latin1.encode('$out~>');
}

/// LZW as PDF writes it: 9–12 bit codes, clear first, EarlyChange 1.
List<int> lzw(List<int> data) {
  final table = <String, int>{
    for (var i = 0; i < 256; i++) String.fromCharCode(i): i,
  };
  var width = 9, next = 258, buf = 0, bits = 0;
  final out = <int>[];
  void emit(int code) {
    buf = (buf << width) | code;
    bits += width;
    while (bits >= 8) {
      out.add((buf >> (bits - 8)) & 0xFF);
      bits -= 8;
    }
  }

  emit(256);
  var w = '';
  for (final b in data) {
    final c = String.fromCharCode(b);
    if (table.containsKey(w + c)) {
      w += c;
      continue;
    }
    emit(table[w]!);
    table[w + c] = next++;
    if (next + 1 > (1 << width) && width < 12) width++;
    w = c;
  }
  if (w.isNotEmpty) emit(table[w]!);
  emit(257);
  if (bits > 0) out.add((buf << (8 - bits)) & 0xFF);
  return out;
}
