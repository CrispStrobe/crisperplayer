import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crisperplayer/providers/providers.dart';
import 'package:crisperplayer/screens/read_aloud_screen.dart';
import 'package:crisperplayer/services/read_aloud/read_aloud_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// Writes a ZIP with stored or raw-deflated entries.
List<int> zip(Map<String, String> files, {Set<String> deflate = const {}}) {
  final out = BytesBuilder();
  final central = BytesBuilder();
  var count = 0;
  for (final MapEntry(key: name, value: text) in files.entries) {
    final data = utf8.encode(text);
    final packed = deflate.contains(name)
        ? ZLibEncoder(raw: true).convert(data)
        : data;
    final method = deflate.contains(name) ? 8 : 0;
    final nameBytes = utf8.encode(name);
    final offset = out.length;
    final local = ByteData(30)
      ..setUint32(0, 0x04034b50, Endian.little)
      ..setUint16(8, method, Endian.little)
      ..setUint32(18, packed.length, Endian.little)
      ..setUint32(22, data.length, Endian.little)
      ..setUint16(26, nameBytes.length, Endian.little);
    out
      ..add(local.buffer.asUint8List())
      ..add(nameBytes)
      ..add(packed);
    final entry = ByteData(46)
      ..setUint32(0, 0x02014b50, Endian.little)
      ..setUint16(10, method, Endian.little)
      ..setUint32(20, packed.length, Endian.little)
      ..setUint32(24, data.length, Endian.little)
      ..setUint16(28, nameBytes.length, Endian.little)
      ..setUint32(42, offset, Endian.little);
    central
      ..add(entry.buffer.asUint8List())
      ..add(nameBytes);
    count++;
  }
  final start = out.length;
  final directory = central.toBytes();
  out.add(directory);
  final end = ByteData(22)
    ..setUint32(0, 0x06054b50, Endian.little)
    ..setUint16(8, count, Endian.little)
    ..setUint16(10, count, Endian.little)
    ..setUint32(12, directory.length, Endian.little)
    ..setUint32(16, start, Endian.little);
  out.add(end.buffer.asUint8List());
  return out.toBytes();
}

List<int> sampleEpub({bool drm = false}) => zip(
  {
    'mimetype': 'application/epub+zip',
    'META-INF/container.xml':
        '<?xml version="1.0"?><container xmlns="urn:oasis:names:tc:opendocument:xmlns:container"><rootfiles><rootfile full-path="OEBPS/content.opf" media-type="application/oebps-package+xml"/></rootfiles></container>',
    if (drm) 'META-INF/encryption.xml': '<encryption/>',
    'OEBPS/content.opf':
        '<?xml version="1.0"?><package xmlns="http://www.idpf.org/2007/opf" xmlns:dc="http://purl.org/dc/elements/1.1/"><metadata><dc:title>The Test Book</dc:title><dc:creator>Ann Writer</dc:creator></metadata><manifest><item id="nav" href="nav.xhtml" media-type="application/xhtml+xml"/><item id="c2" href="text/two.xhtml" media-type="application/xhtml+xml"/><item id="c1" href="text/one.xhtml" media-type="application/xhtml+xml"/></manifest><spine><itemref idref="nav" linear="no"/><itemref idref="c1"/><itemref idref="c2"/></spine></package>',
    'OEBPS/nav.xhtml':
        '<html xmlns="http://www.w3.org/1999/xhtml"><body><p>Contents</p></body></html>',
    'OEBPS/text/one.xhtml':
        '<html xmlns="http://www.w3.org/1999/xhtml"><head><title>x</title><style>p{}</style></head><body><h1>Chapter One</h1><p>It was late. The rain fell.</p><div><p>Nobody <em>came</em>.</p></div></body></html>',
    'OEBPS/text/two.xhtml':
        '<html xmlns="http://www.w3.org/1999/xhtml"><body><h2>Chapter Two</h2><p>Morning came! "Who is there?" she asked.</p></body></html>',
  },
  deflate: {'OEBPS/text/one.xhtml'},
);

class FakeEngine implements SpeechEngine {
  final List<Voice> installed;
  final spoken = <(String, String?, double)>[];
  Completer<bool>? _current;
  bool autoFinish = true;
  FakeEngine({
    this.installed = const [(id: 'v1', name: 'Voice 1', language: 'en')],
  });

  @override
  Future<List<Voice>> voices() async => installed;

  @override
  Future<bool> speak(String text, {String? voice, double rate = 1.0}) {
    spoken.add((text, voice, rate));
    if (autoFinish) return Future.value(true);
    return (_current = Completer<bool>()).future;
  }

  void finish() => _current?.complete(true);

  @override
  Future<void> stop() async {
    final c = _current;
    if (c != null && !c.isCompleted) c.complete(false);
  }
}

void main() {
  late Directory dir;
  setUp(() async => dir = await Directory.systemTemp.createTemp('read_'));
  tearDown(() => dir.delete(recursive: true));

  test('EPUB text in spine order: chapters, paragraphs, sentences', () {
    final doc = TextDocument.epub(sampleEpub());
    expect(doc.title, 'The Test Book');
    expect(doc.author, 'Ann Writer');
    expect(doc.sections.map((s) => s.title), ['Chapter One', 'Chapter Two']);
    expect(doc.sections[0].paragraphs, [
      ['Chapter One'],
      ['It was late.', 'The rain fell.'],
      ['Nobody came.'],
    ]);
    expect(doc.sections[1].paragraphs[1], [
      'Morning came!',
      '"Who is there?" she asked.',
    ]);
  });

  test('protected and broken books are refused clearly', () {
    expect(
      () => TextDocument.epub(sampleEpub(drm: true)),
      throwsA(
        isA<FormatException>().having((e) => e.message, 'm', contains('DRM')),
      ),
    );
    expect(
      () => TextDocument.epub(utf8.encode('not a zip')),
      throwsFormatException,
    );
  });

  test('plain text paragraphs split on blank lines', () {
    final doc = TextDocument.plain(
      'One. Two.\n\n\nThree\nlines.',
      title: 'Notes',
    );
    expect(doc.sections.single.paragraphs, [
      ['One.', 'Two.'],
      ['Three lines.'],
    ]);
  });

  Future<File> epubFile() async {
    final file = File('${dir.path}/book.epub');
    await file.writeAsBytes(sampleEpub());
    return file;
  }

  test('reads across chapters; the place survives a restart', () async {
    final engine = FakeEngine();
    final service = ReadAloudService(
      storageDirectory: () async => dir,
      engine: engine,
    );
    final id = await service.import(await epubFile());
    await service.open(id);
    expect(service.message, isNull);
    await service.play();
    expect(engine.spoken.map((s) => s.$1), [
      'Chapter One',
      'It was late.',
      'The rain fell.',
      'Nobody came.',
      'Chapter Two',
      'Morning came!',
      '"Who is there?" she asked.',
    ]);
    expect(service.playing, isFalse, reason: 'stops at the end');

    await service.seek(const TextPosition(0, 1, 1));
    final again = ReadAloudService(
      storageDirectory: () async => dir,
      engine: engine,
    );
    await again.open(id);
    expect(again.current!.position, const TextPosition(0, 1, 1));
    expect(again.items.single.document.title, 'The Test Book');
  });

  test('pause, speed and voice changes keep the sentence', () async {
    final engine = FakeEngine(
      installed: const [
        (id: 'v1', name: 'Voice 1', language: 'en'),
        (id: 'v2', name: 'Voice 2', language: 'en'),
      ],
    )..autoFinish = false;
    final service = ReadAloudService(
      storageDirectory: () async => dir,
      engine: engine,
    );
    final id = await service.import(await epubFile());
    await service.open(id);
    final reading = service.play();
    await Future<void>.delayed(Duration.zero);
    engine.finish(); // 'Chapter One' done
    await Future<void>.delayed(Duration.zero);
    expect(service.current!.position, const TextPosition(0, 1, 0));
    await service.configure(rate: 1.5, voice: 'v2');
    await Future<void>.delayed(Duration.zero);
    expect(service.current!.position, const TextPosition(0, 1, 0));
    expect(engine.spoken.last, ('It was late.', 'v2', 1.5));
    await service.stop();
    await reading;
    expect(service.playing, isFalse);
    expect(service.current!.position, const TextPosition(0, 1, 0));
    await service.move(paragraphs: 1);
    expect(service.current!.position, const TextPosition(0, 2, 0));
    await service.move(sentences: -1);
    expect(service.current!.position, const TextPosition(0, 1, 1));
    await service.move(sections: 1);
    expect(service.current!.position, const TextPosition(1, 0, 0));
  });

  test('a missing voice falls back; no voice at all is explained', () async {
    final engine = FakeEngine();
    final service = ReadAloudService(
      storageDirectory: () async => dir,
      engine: engine,
    );
    final id = await service.import(await epubFile());
    await service.open(id);
    await service.configure(voice: 'gone');
    final later = ReadAloudService(
      storageDirectory: () async => dir,
      engine: engine,
    );
    await later.open(id);
    expect(later.message, contains('no longer installed'));
    expect(later.current!.voice, isNull);

    final mute = ReadAloudService(
      storageDirectory: () async => dir,
      engine: FakeEngine(installed: const []),
    );
    await mute.open(id);
    expect(mute.message, contains('No system voice'));
    await mute.play();
    expect(mute.playing, isFalse);
  });

  Future<(ReadAloudService, String)> reader(
    WidgetTester tester,
    FakeEngine engine,
  ) async {
    final file = File('${dir.path}/book.epub');
    late String id;
    late ReadAloudService service;
    await tester.runAsync(() async {
      // Built in the real zone, so its save chain runs on real I/O.
      service = ReadAloudService(
        storageDirectory: () async => dir,
        engine: engine,
      );
      await file.writeAsBytes(sampleEpub());
      id = await service.import(file);
      await service.open(id);
    });
    await tester.pumpWidget(
      ProviderScope(
        overrides: [readAloudProvider.overrideWith((ref) => service)],
        child: MaterialApp(home: ReaderScreen(id: id)),
      ),
    );
    for (var i = 0; i < 5; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump();
    }
    return (service, id);
  }

  testWidgets('the reader labels its place and controls', (tester) async {
    final semantics = tester.ensureSemantics();
    final (service, _) = await reader(tester, FakeEngine()..autoFinish = false);
    expect(
      find.bySemanticsLabel(RegExp(r'^Chapter One, paragraph 1 of 3')),
      findsOneWidget,
    );
    for (final label in [
      'Read aloud',
      'Next sentence',
      'Previous sentence',
      'Next paragraph',
      'Previous paragraph',
      'Chapters',
    ]) {
      expect(find.byTooltip(label), findsOneWidget, reason: label);
    }
    await tester.tap(find.byTooltip('Next paragraph'));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await tester.pump();
    expect(
      find.bySemanticsLabel(RegExp(r'^Chapter One, paragraph 2 of 3')),
      findsOneWidget,
    );
    await tester.runAsync(service.stop);
    semantics.dispose();
  });

  testWidgets('without a voice, reading is disabled and explained', (
    tester,
  ) async {
    await reader(tester, FakeEngine(installed: const []));
    expect(find.textContaining('No system voice'), findsOneWidget);
    final play = tester.widget<IconButton>(
      find.byKey(const Key('reader-play')),
    );
    expect(play.onPressed, isNull);
  });
}
