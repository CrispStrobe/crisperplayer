import 'package:crisperplayer/providers/providers.dart';
import 'package:crisperplayer/screens/radio_screen.dart';
import 'package:crisperplayer/services/db/app_database.dart';
import 'package:crisperplayer/services/radio/radio_service.dart';
import 'package:crisperplayer/widgets/mini_player.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/playback_harness.dart';

void main() {
  late PlaybackHarness h;
  late RadioService radio;

  Widget app(Widget home, List<RadioStation> stations) => ProviderScope(
    overrides: [
      playbackProvider.overrideWithValue(h.playback),
      stationLogosProvider.overrideWithValue(false),
      radioServiceProvider.overrideWithValue(radio),
      radioStationsProvider.overrideWith((ref) => Stream.value(stations)),
    ],
    child: MaterialApp(home: home),
  );

  testWidgets(
    'empty list explains how to add a station; bad links are refused',
    (tester) async {
      h = PlaybackHarness();
      await tester.runAsync(h.init);
      radio = RadioService(h.db);
      await tester.pumpWidget(app(const RadioScreen(), const []));
      await tester.pumpAndSettle();
      expect(find.text('No stations yet'), findsOneWidget);

      await tester.tap(find.byTooltip('Add station by link'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('station-link')),
        'ftp://radio.example/live',
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Add'));
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pumpAndSettle();
      expect(
        find.text('Only http:// and https:// station links are supported'),
        findsOneWidget,
      );
      expect(await tester.runAsync(radio.stations), isEmpty);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.runAsync(h.dispose);
    },
  );

  testWidgets('tapping a station plays it live in the screen and mini player', (
    tester,
  ) async {
    h = PlaybackHarness();
    await tester.runAsync(h.init);
    radio = RadioService(h.db);
    final station = (await tester.runAsync(
      () => radio.save(
        name: 'Test FM',
        streamUrl: Uri.parse('http://radio.example:8000/live'),
      ),
    ))!;
    await tester.pumpWidget(app(const RadioScreen(), [station]));
    await tester.pumpAndSettle();
    expect(find.text('radio.example'), findsOneWidget);
    expect(find.byTooltip('Not encrypted (HTTP)'), findsOneWidget);

    await tester.runAsync(() async {
      await tester.tap(find.text('Test FM'));
      await h.flush();
    });
    h.backend.title('Artist – Song');
    await tester.pumpAndSettle();
    expect(h.playback.isLive, isTrue);
    expect(find.byKey(const ValueKey('radio-now-playing')), findsOneWidget);
    expect(find.text('LIVE'), findsOneWidget);
    expect(find.text('Artist – Song'), findsOneWidget);
    expect(find.byTooltip('Stop'), findsOneWidget);

    await tester.pumpWidget(app(const Scaffold(body: MiniPlayer()), [station]));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('live-mini-player')), findsOneWidget);
    expect(find.text('Test FM'), findsOneWidget);
    await tester.runAsync(() async {
      await tester.tap(find.byTooltip('Close radio'));
      await h.flush();
    });
    await tester.pumpAndSettle();
    expect(h.playback.isLive, isFalse);
    expect(find.byKey(const ValueKey('live-mini-player')), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.runAsync(h.dispose);
  });
}
