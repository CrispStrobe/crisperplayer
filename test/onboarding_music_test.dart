import 'package:crisperplayer/providers/providers.dart';
import 'package:crisperplayer/screens/onboarding_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('onboarding offers audiobook and music import', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          libraryBooksProvider.overrideWith((ref) => Stream.value(const [])),
        ],
        child: const MaterialApp(home: OnboardingScreen()),
      ),
    );
    await tester.pump();

    expect(find.text('Import audiobooks'), findsOneWidget);
    expect(find.text('Import music album'), findsOneWidget);
    expect(
      find.textContaining('Books keep progress and bookmarks'),
      findsOneWidget,
    );
  });
}
