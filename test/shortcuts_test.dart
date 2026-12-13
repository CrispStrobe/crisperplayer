import 'package:crisperplayer/providers/providers.dart';
import 'package:crisperplayer/screens/shortcuts_screen.dart';
import 'package:crisperplayer/services/db/app_database.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('only plain https links without credentials are kept', () {
    expect(
      validShortcutUrl(' https://music.example/album/123?si=abc ').toString(),
      'https://music.example/album/123?si=abc',
    );
    for (final bad in [
      'http://music.example/album/1',
      'spotify:album:1',
      'https://user:pw@music.example/a',
      'https://media.example/web?X-Plex-Token=abc',
      'https://shelf.example/item/1?token=abc',
      'https:///nohost',
      'https://e.example/${'a' * 2100}',
    ]) {
      expect(() => validShortcutUrl(bad), throwsFormatException, reason: bad);
    }
  });

  test('shortcuts survive a backup; a bad restored link is refused', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    await db.addShortcut('  A   Film ', 'https://watch.example/title/9');
    final backup = await db.exportAllJson();
    final other = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(other.close);
    await other.importAllJson(backup);
    final restored = (await other.shortcuts()).single;
    expect(restored.title, 'A Film');
    expect(restored.url, 'https://watch.example/title/9');

    final tampered = Map<String, dynamic>.of(backup)
      ..['externalShortcuts'] = [
        {...restored.toJson(), 'id': 'x', 'url': 'javascript:alert(1)'},
      ];
    await expectLater(other.importAllJson(tampered), throwsFormatException);
    expect(await other.shortcuts(), hasLength(1), reason: 'nothing written');
  });

  testWidgets('add, label with destination, refuse a token link, remove', (
    tester,
  ) async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [appDatabaseProvider.overrideWithValue(db)],
        child: const MaterialApp(home: ShortcutsScreen()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('does not play them'), findsOneWidget);

    Future<void> add(String title, String url) async {
      await tester.tap(find.byKey(const Key('shortcut-add')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('shortcut-title')), title);
      await tester.enterText(find.byKey(const Key('shortcut-url')), url);
      await tester.tap(find.byKey(const Key('shortcut-save')));
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pumpAndSettle();
    }

    await add('Secret', 'https://shelf.example/i/1?token=abc');
    expect(find.textContaining('sign-in token'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    await add('Night Album', 'https://www.music.example/album/7');
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pumpAndSettle();
    expect(find.text('Night Album'), findsOneWidget);
    expect(find.text('Opens on music.example'), findsOneWidget);

    await tester.tap(find.byTooltip('Remove shortcut Night Album'));
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pumpAndSettle();
    expect(find.text('Night Album'), findsNothing);
  });
}
