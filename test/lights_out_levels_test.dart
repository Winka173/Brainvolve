import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/games/problem_solving/lights_out_screen.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late MemorySqlStore store;
  setUp(() => store = MemorySqlStore(NativeDatabase.memory()));
  tearDown(() => store.close());

  Future<void> open(WidgetTester tester) async {
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: LightsOutScreen(initialSeed: 2, store: store, levelStore: store),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> click(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pump();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  testWidgets('levels mode appears, steps within unlocked range, starts', (
    tester,
  ) async {
    await open(tester);
    await click(tester, find.text('Levels'));
    expect(find.text('Level 1'), findsOneWidget);
    expect(find.text('0 of 999 done'), findsOneWidget);
    // Free-play difficulty chips are hidden in level mode.
    expect(find.text('Standard'), findsNothing);
    // Locked at level 1: cannot step forward or back.
    await click(tester, find.byIcon(Icons.chevron_right_rounded));
    expect(find.text('Level 2'), findsNothing);
    await click(tester, find.text('Start session'));
    expect(find.textContaining('Level 1 ·'), findsOneWidget);
  });

  testWidgets('completing levels opens the next one', (tester) async {
    await store.completePuzzleLevel('PRB16', 1);
    await store.completePuzzleLevel('PRB16', 2);
    await open(tester);
    await click(tester, find.text('Levels'));
    expect(find.text('2 of 999 done'), findsOneWidget);
    await click(tester, find.byIcon(Icons.chevron_right_rounded));
    expect(find.text('Level 2'), findsOneWidget);
    await click(tester, find.byIcon(Icons.chevron_right_rounded));
    expect(find.text('Level 3'), findsOneWidget);
    // Level 4 still locked.
    await click(tester, find.byIcon(Icons.chevron_right_rounded));
    expect(find.text('Level 4'), findsNothing);
  });

  testWidgets('free play stays the default and shows difficulty chips', (
    tester,
  ) async {
    await open(tester);
    expect(find.text('Free play'), findsOneWidget);
    expect(find.text('Standard'), findsOneWidget);
    expect(find.text('Level 1'), findsNothing);
  });
}
