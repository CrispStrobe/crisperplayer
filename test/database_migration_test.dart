import 'dart:io';

import 'package:crisperplayer/services/db/app_database.dart';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final prior in [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14]) {
    test(
      'version-$prior library upgrades without losing books or bookmarks',
      () async {
        final dir = await Directory.systemTemp.createTemp('crisper_migration_');
        final file = File('${dir.path}/library.sqlite');
        var db = AppDatabase.forTesting(NativeDatabase(file));
        try {
          await db.upsertBook(
            BooksCompanion.insert(
              id: 'a',
              title: 'Original',
              filePathsJson: '["/a.mp3"]',
              addedAtMs: 1,
              lastPositionMs: const Value(42000),
              totalProgress: const Value(.42),
              lastPositionFilePath: const Value('/a.mp3'),
              totalDurationMs: const Value(100000),
            ),
          );
          await db.insertBookmark(
            BookmarksCompanion.insert(
              id: 'bm',
              bookId: 'a',
              title: 'Place',
              filePath: '/a.mp3',
              positionMs: 1000,
              bookPositionMs: 1000,
              createdAtMs: 1,
            ),
          );
          // Reconstruct the actual older schema, including pre-coverage v5.
          if (prior < 15) {
            await db.customStatement('DROP TABLE external_shortcuts');
          }
          if (prior < 14) await db.customStatement('DROP TABLE transcripts');
          if (prior >= 10 && prior < 14) {
            await db.customStatement(
              'ALTER TABLE podcasts DROP COLUMN auto_download',
            );
            for (final column in [
              'chapters_url',
              'transcript_url',
              'transcript_type',
              'transcript_language',
            ]) {
              await db.customStatement(
                'ALTER TABLE podcast_episodes DROP COLUMN $column',
              );
            }
          }
          if (prior >= 10 && prior < 13) {
            for (final column in ['license', 'license_url']) {
              await db.customStatement(
                'ALTER TABLE podcasts DROP COLUMN $column',
              );
            }
          }
          if (prior >= 9 && prior < 12) {
            for (final column in [
              'codec',
              'bitrate',
              'hls',
              'country_code',
              'language',
              'tags',
              'logo_url',
              'directory_uuid',
            ]) {
              await db.customStatement(
                'ALTER TABLE radio_stations DROP COLUMN $column',
              );
            }
          }
          if (prior < 11) {
            await db.customStatement('DROP TABLE catalog_imports');
          }
          if (prior < 10) {
            await db.customStatement('DROP TABLE podcast_episodes');
            await db.customStatement('DROP TABLE podcasts');
          }
          if (prior < 9) await db.customStatement('DROP TABLE radio_stations');
          if (prior < 7) {
            await db.customStatement('DROP TABLE listening_journal');
          }
          if (prior < 6) {
            await db.customStatement('DROP TABLE playback_coverage');
          }
          if (prior < 5) await db.customStatement('DROP TABLE played_passages');
          if (prior < 4) await db.customStatement('DROP TABLE remote_links');
          if (prior < 3) {
            await db.customStatement('DROP TABLE playback_queue');
            for (final column in [
              'series',
              'series_order',
              'collection',
              'playback_preferences_json',
              'finished_override',
            ]) {
              await db.customStatement('ALTER TABLE books DROP COLUMN $column');
            }
          }
          if (prior < 8) {
            for (final column in [
              'media_type',
              'album_artist',
              'genre',
              'year',
            ]) {
              await db.customStatement('ALTER TABLE books DROP COLUMN $column');
            }
            // The v1 schema also predates book_tracks.
            if (prior > 1) {
              for (final column in [
                'track_title',
                'track_number',
                'disc_number',
              ]) {
                await db.customStatement(
                  'ALTER TABLE book_tracks DROP COLUMN $column',
                );
              }
            }
          }
          if (prior == 1) await db.customStatement('DROP TABLE book_tracks');
          if (prior >= 9) {
            await db.customStatement(
              "INSERT INTO radio_stations (id, name, stream_url, homepage, "
              "favorite, added_at_ms) VALUES "
              "('s', 'Old FM', 'https://radio.example/live', '', 1, 1)",
            );
          }
          await db.customStatement('PRAGMA user_version = $prior');
          await db.close();
          db = AppDatabase.forTesting(NativeDatabase(file));
          final migrated = (await db.getBook('a'))!;
          expect(migrated.title, 'Original');
          expect(migrated.lastPositionMs, 42000);
          expect(migrated.totalProgress, .42);
          expect(migrated.playbackPreferencesJson, '{}');
          expect(await db.queue(), isEmpty);
          expect(await db.bookmarksFor('a'), hasLength(1));
          expect(await db.tracksFor('a'), isEmpty);
          final version = await db
              .customSelect('PRAGMA user_version')
              .getSingle();
          expect(version.read<int>('user_version'), 15);
          expect(await db.shortcuts(), isEmpty);
          final stations = await db.select(db.radioStations).get();
          if (prior >= 9) {
            expect(stations.single.name, 'Old FM');
            expect(stations.single.codec, '');
            expect(stations.single.bitrate, 0);
          } else {
            expect(stations, isEmpty);
          }
          expect(migrated.mediaType, 'audiobook');
          expect(migrated.albumArtist, '');
          expect(await db.select(db.listeningJournal).get(), isEmpty);
          expect(await db.playedPassagesFor('a'), isEmpty);
          expect(await db.coverageFor('a'), isEmpty);
          final indexes = await db
              .customSelect("PRAGMA index_list('played_passages')")
              .get();
          expect(
            indexes.map((row) => row.read<String>('name')),
            contains('played_passages_book_recency'),
          );
          final coverageIndexes = await db
              .customSelect("PRAGMA index_list('playback_coverage')")
              .get();
          expect(
            coverageIndexes.map((row) => row.read<String>('name')),
            contains('playback_coverage_book_file_start'),
          );
        } finally {
          await db.close();
          await dir.delete(recursive: true);
        }
      },
    );
  }
  test(
    'version-five migration seeds only the exact union of retained physical ranges',
    () async {
      final dir = await Directory.systemTemp.createTemp(
        'crisper_coverage_migration_',
      );
      final file = File('${dir.path}/library.sqlite');
      var db = AppDatabase.forTesting(NativeDatabase(file));
      try {
        await db.upsertBook(
          BooksCompanion.insert(
            id: 'a',
            title: 'Original',
            filePathsJson: '["/a.mp3"]',
            addedAtMs: 1,
            lastPositionMs: const Value(90000),
          ),
        );
        await db.insertHistory(
          ListeningHistoryCompanion.insert(
            id: 'session',
            bookId: 'a',
            startedAtMs: 1,
            startMs: const Value(0),
            endMs: const Value(90000),
            listenedMs: const Value(1000),
          ),
        );
        for (final range in [(10000, 20000), (15000, 30000), (40000, 50000)]) {
          await db
              .into(db.playedPassages)
              .insert(
                PlayedPassagesCompanion.insert(
                  bookId: 'a',
                  filePath: '/a.mp3',
                  startMs: range.$1,
                  endMs: range.$2,
                  heardAtMs: 1,
                ),
              );
        }
        await db.customStatement('DROP TABLE catalog_imports');
        await db.customStatement('DROP TABLE podcast_episodes');
        await db.customStatement('DROP TABLE podcasts');
        await db.customStatement('DROP TABLE radio_stations');
        await db.customStatement('DROP TABLE listening_journal');
        await db.customStatement('DROP TABLE playback_coverage');
        for (final column in ['media_type', 'album_artist', 'genre', 'year']) {
          await db.customStatement('ALTER TABLE books DROP COLUMN $column');
        }
        for (final column in ['track_title', 'track_number', 'disc_number']) {
          await db.customStatement(
            'ALTER TABLE book_tracks DROP COLUMN $column',
          );
        }
        await db.customStatement('PRAGMA user_version = 5');
        await db.close();
        db = AppDatabase.forTesting(NativeDatabase(file));
        expect(
          (await db.coverageFor(
            'a',
          )).map((range) => (range.startMs, range.endMs)),
          [(10000, 30000), (40000, 50000)],
        );
        expect((await db.getBook('a'))!.lastPositionMs, 90000);
        expect(await db.historyFor('a'), hasLength(1));
        expect(await db.select(db.listeningJournal).get(), isEmpty);
      } finally {
        await db.close();
        await dir.delete(recursive: true);
      }
    },
  );
  test(
    'SMB download identity and bookmarks survive metadata restore',
    () async {
      final original = AppDatabase.forTesting(NativeDatabase.memory());
      final restored = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(original.close);
      addTearDown(restored.close);
      for (final id in ['nas-book', 'local-book']) {
        await original.upsertBook(
          BooksCompanion.insert(
            id: id,
            title: id,
            filePathsJson: '["/managed/$id.wav"]',
            addedAtMs: 1,
          ),
        );
      }
      const origin = 'smb://nas.local/Books/Shelf/';
      final link = RemoteLinksCompanion.insert(
        bookId: 'nas-book',
        serverUrl: origin,
        itemId: '/Shelf/Book',
        userId: 'reader',
      );
      await original.into(original.remoteLinks).insert(link);
      await original.insertBookmark(
        BookmarksCompanion.insert(
          id: 'mark',
          bookId: 'nas-book',
          title: 'Chapter 2',
          filePath: '/managed/nas-book.wav',
          positionMs: 1200,
          bookPositionMs: 1200,
          createdAtMs: 2,
        ),
      );
      final backup = await original.exportAllJson();
      final originRow = (backup['remoteLinks'] as List).single as Map;
      for (final invalid in [
        'smb://nas.local/',
        'smb://u:pw@nas.local/Books',
        'smb://nas.local/Books?token=sensitive',
      ]) {
        await expectLater(
          restored.importAllJson({
            ...backup,
            'remoteLinks': [
              {...originRow, 'serverUrl': invalid},
            ],
          }),
          throwsFormatException,
        );
        expect(await restored.allBooks, isEmpty);
      }
      await restored.importAllJson(backup);
      expect(
        (await restored.allBooks).map((book) => book.id),
        unorderedEquals(['nas-book', 'local-book']),
      );
      expect(
        (await restored.select(restored.remoteLinks).getSingle()).toJson(),
        originRow,
      );
      expect((await restored.bookmarksFor('nas-book')).single.positionMs, 1200);
    },
  );
  test(
    'export/import roundtrip preserves tracks; repeated import keeps children',
    () async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      try {
        await db.upsertBook(
          BooksCompanion.insert(
            id: 'a',
            title: 'Original',
            filePathsJson: '["/a.mp3"]',
            addedAtMs: 1,
          ),
        );
        await db.replaceTracks('a', [
          BookTracksCompanion.insert(
            bookId: 'a',
            trackIndex: 0,
            filePath: '/a.mp3',
            durationMs: const Value(10000),
          ),
        ]);
        await db.insertBookmark(
          BookmarksCompanion.insert(
            id: 'bm',
            bookId: 'a',
            title: 'Place',
            filePath: '/a.mp3',
            positionMs: 1000,
            bookPositionMs: 1000,
            createdAtMs: 1,
          ),
        );
        final exported = await db.exportAllJson();
        await db.importAllJson(exported);
        expect((await db.tracksFor('a')).single.durationMs, 10000);
        expect(await db.bookmarksFor('a'), hasLength(1));
        // A book-only update must not delete its existing related rows.
        await db.importAllJson({
          'books': [
            {
              'id': 'a',
              'title': 'Updated',
              'filePathsJson': '["/a.mp3"]',
              'addedAtMs': 1,
            },
          ],
        });
        expect(await db.bookmarksFor('a'), hasLength(1));
        expect(await db.tracksFor('a'), hasLength(1));
      } finally {
        await db.close();
      }
    },
  );
  test(
    'malformed imports roll back all rows and future versions are rejected',
    () async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      try {
        final data = {
          'version': 2,
          'books': [
            {
              'id': 'a',
              'title': 'Valid',
              'filePathsJson': '[]',
              'addedAtMs': 1,
            },
            {'id': 'b', 'title': 123},
          ],
        };
        await expectLater(db.importAllJson(data), throwsA(anything));
        expect(await db.allBooks, isEmpty);
        await expectLater(
          db.importAllJson({'version': 99}),
          throwsFormatException,
        );
      } finally {
        await db.close();
      }
    },
  );
}
