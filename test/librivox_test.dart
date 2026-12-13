import 'dart:convert';
import 'dart:io';

import 'package:crisperplayer/providers/providers.dart';
import 'package:crisperplayer/screens/librivox_screen.dart';
import 'package:crisperplayer/services/catalog/librivox.dart';
import 'package:crisperplayer/services/db/app_database.dart';
import 'package:crisperplayer/services/library_service.dart';
import 'package:crisperplayer/services/transfer/direct_audio_import.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

final _search = File('test/fixtures/librivox_search.json').readAsStringSync();
final _rss = File('test/fixtures/librivox_rss_3643.xml').readAsStringSync();

/// Stands in for the network download: writes a stub file per section.
class _FakeDownload implements DirectAudioImport {
  final List<String> urls;
  _FakeDownload(this.urls);

  @override
  Future<File> downloadTo(
    String url,
    Directory destination,
    String baseName, {
    void Function(int received, int? total)? onProgress,
  }) async {
    urls.add(url);
    onProgress?.call(10, 10);
    return File('${destination.path}/$baseName.mp3').writeAsBytes([1, 2, 3]);
  }

  @override
  bool cancel() => true;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  group('LibriVoxClient', () {
    test('parses projects with sections, readers and translators', () async {
      final requests = <Uri>[];
      final client = LibriVoxClient(
        clientFactory: () => MockClient((r) async {
          requests.add(r.url);
          return http.Response.bytes(utf8.encode(_search), 200);
        }),
        sleep: (_) async {},
      );
      final books = await client.search('alice');
      expect(requests.single.queryParameters['title'], '^alice');
      expect(requests.single.queryParameters['extended'], '1');
      expect(requests.single.queryParameters['limit'], '25');
      expect(books.map((b) => b.id), ['200', '3643']);
      final english = books.first;
      expect(english.authorNames, 'Lewis Carroll');
      expect(english.readers, hasLength(4), reason: 'one reader per section');
      expect(english.catalogUrl!.scheme, 'https');
      expect(english.rssUrl, Uri.parse('https://librivox.org/rss/200'));
      final german = books.last;
      expect(german.language, 'German');
      expect(german.translators.single.name, 'Antonie Zimmermann');
      expect(german.readers, ['Kara Shallenberg (1969-2023)', 'Elli']);
      expect(german.sections.map((s) => s.number), [1, 2, 3, 4]);

      // Identical searches are cached; language narrows locally.
      expect(
        (await client.search('alice', language: 'german')).single.id,
        '3643',
      );
      expect(requests, hasLength(1));

      final byAuthor = await client.search(
        'carroll',
        field: LibriVoxField.author,
      );
      expect(byAuthor, hasLength(2));
      expect(requests.last.queryParameters['author'], 'carroll');
    });

    test('empty results, pacing and Retry-After', () async {
      final sleeps = <Duration>[];
      var now = DateTime.utc(2026);
      var calls = 0;
      final client = LibriVoxClient(
        clientFactory: () => MockClient((r) async {
          calls++;
          if (calls == 2) {
            return http.Response('', 429, headers: {'retry-after': '3'});
          }
          return http.Response(
            '{"error":"Audiobooks could not be found"}',
            200,
          );
        }),
        now: () => now,
        sleep: (d) async {
          sleeps.add(d);
          now = now.add(d);
        },
      );
      expect(await client.search('nothing'), isEmpty);
      expect(await client.search('other'), isEmpty);
      // Second request waits the minimum interval, then honors Retry-After.
      expect(sleeps, [const Duration(seconds: 1), const Duration(seconds: 3)]);
      expect(calls, 3);
      await expectLater(
        client.search('x' * 101),
        throwsA(isA<LibriVoxException>()),
      );
    });
  });

  group('LibriVoxImporter', () {
    late AppDatabase db;
    late LibraryService library;
    late Directory root;
    late List<String> downloads;
    late LibriVoxImporter importer;
    late LibriVoxBook german;

    setUp(() async {
      db = AppDatabase.forTesting(NativeDatabase.memory());
      root = await Directory.systemTemp.createTemp('crisper-lv-test-');
      library = LibraryService(
        db,
        storageDirectory: () async => root,
        probeDuration: (_) async => const Duration(seconds: 1),
      );
      downloads = [];
      final client = LibriVoxClient(
        clientFactory: () => MockClient(
          (r) async => http.Response.bytes(
            utf8.encode(r.url.path.startsWith('/rss/') ? _rss : _search),
            200,
          ),
        ),
        sleep: (_) async {},
      );
      german = (await client.search('alice')).last;
      importer = LibriVoxImporter(
        db,
        library,
        client,
        download: () => _FakeDownload(downloads),
        staging: () => root.createTemp('stage-'),
      );
    });
    tearDown(() async {
      await db.close();
      await root.delete(recursive: true);
    });

    test(
      'a multi-reader title imports once, in catalog order, with credits',
      () async {
        final progress = <int>[];
        final ids = await Future.wait([
          importer.import(german, onProgress: (s, n, r, t) => progress.add(s)),
          importer.import(german),
        ]);
        expect(ids.toSet(), hasLength(1));
        expect(downloads, hasLength(4));
        expect(
          downloads.first,
          endsWith('alicesabenteuer_01_carroll_64kb.mp3'),
        );
        expect(downloads.every((u) => u.startsWith('https://')), isTrue);
        expect(progress, [1, 2, 3, 4]);

        final book = (await db.getBook(ids.first))!;
        expect(book.title, "Alice's Abenteuer im Wunderland");
        expect(book.author, 'Lewis Carroll');
        final files = (jsonDecode(book.filePathsJson) as List).cast<String>();
        expect(files, hasLength(4));
        expect(files.first, contains('001 - '));
        expect(files.last, contains('004 - '));

        final row = (await db.select(db.catalogImports).get()).single;
        expect(row.sourceId, '3643');
        final credits = jsonDecode(row.creditsJson) as Map;
        expect(credits['translators'], ['Antonie Zimmermann']);
        expect(credits['readers'], hasLength(2));

        // Imported once: a later request reuses the book without downloads.
        expect(await importer.import(german), ids.first);
        expect(downloads, hasLength(4));
        // Staging is cleaned up.
        expect(
          root.listSync().whereType<Directory>().where(
            (d) => d.path.contains('stage-'),
          ),
          isEmpty,
        );
      },
    );

    test('file labels are safe and ordered', () {
      expect(
        LibriVoxImporter.fileLabel(7, 'Kapitel 7: "Ein/toller" Tee?'),
        '007 - Kapitel 7 Ein toller Tee',
      );
      expect(LibriVoxImporter.fileLabel(12, '   '), '012');
    });
  });

  testWidgets('search lists titles; details show credits and rights note', (
    tester,
  ) async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    final client = LibriVoxClient(
      clientFactory: () => MockClient(
        (r) async => http.Response.bytes(utf8.encode(_search), 200),
      ),
      sleep: (_) async {},
    );
    final importer = LibriVoxImporter(
      db,
      LibraryService(db, storageDirectory: () async => throw 0),
      client,
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          libriVoxClientProvider.overrideWithValue(client),
          libriVoxImporterProvider.overrideWithValue(importer),
        ],
        child: const MaterialApp(home: LibriVoxScreen()),
      ),
    );
    expect(find.textContaining('public domain in the USA'), findsOneWidget);
    await tester.enterText(
      find.byKey(const ValueKey('librivox-query')),
      'alice',
    );
    await tester.tap(find.text('Search'));
    // The search runs on real I/O; pump with short real waits until done.
    for (var i = 0; i < 50; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      await tester.pump();
      if (find.byType(LinearProgressIndicator).evaluate().isEmpty) break;
    }
    await tester.pumpAndSettle();
    expect(find.text("Alice's Abenteuer im Wunderland"), findsOneWidget);
    expect(find.textContaining('4 readers'), findsOneWidget);

    await tester.runAsync(() async {
      await tester.tap(find.text("Alice's Abenteuer im Wunderland"));
      await Future<void>.delayed(const Duration(milliseconds: 50));
    });
    await tester.pumpAndSettle();
    expect(find.textContaining('Antonie Zimmermann'), findsOneWidget);
    expect(find.textContaining('Lewis Carroll (1832–1898)'), findsOneWidget);
    expect(find.textContaining('Elli'), findsWidgets);
    await tester.scrollUntilVisible(
      find.text('Add to library'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('Add to library'), findsOneWidget);
    expect(find.text('Catalog page on librivox.org'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.runAsync(db.close);
  });
}
