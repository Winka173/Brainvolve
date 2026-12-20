import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/games/framework/puzzle_levels.dart';
import 'package:cognivia/games/problem_solving/water_sort_rules.dart';
import 'package:cognivia/games/problem_solving/water_sort_screen.dart';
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
        home: WaterSortScreen(initialSeed: 2, store: store, levelStore: store),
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

  Finder tube(int index) => find.byKey(ValueKey('water-tube-$index'));

  testWidgets('level mode maps level to seed and tier, unlocks in order', (
    tester,
  ) async {
    await open(tester);
    await click(tester, find.text('Levels'));
    expect(find.text('Level 1'), findsWidgets);
    expect(find.text('0 of 999 done'), findsOneWidget);
    // Level 1 cannot step back, and level 2 is still locked.
    await click(tester, find.byIcon(Icons.chevron_right_rounded));
    expect(find.text('Level 2'), findsNothing);
    expect(find.text('Level 1'), findsWidgets);

    await click(tester, find.text('Start puzzle'));
    final tier = WaterTier.values[puzzleTierIndex(1, WaterTier.values.length)];
    final seed = rampedPuzzleSeed(
      1,
      WaterTier.values.length,
      (seed, tier) => WaterPuzzle.generate(
        seed: seed,
        tier: WaterTier.values[tier],
      ).solution.length.toDouble(),
    );
    final puzzle = WaterPuzzle.generate(seed: seed, tier: tier);
    // The board matches the level seed exactly.
    expect(find.text('Level 1'), findsWidgets);
    for (final move in puzzle.solution) {
      await click(tester, tube(move.from));
      await click(tester, tube(move.to));
    }
    await tester.pumpAndSettle();
    await click(tester, find.text('See results'));
    expect(find.text('Next level'), findsOneWidget);
    expect(await store.loadPuzzleLevels(WaterPuzzle.gameId), {1});
    expect(
      find.text('1 of 999 done'),
      findsNothing,
    ); // progress text is setup-only

    // Next level starts level 2 with its own seed.
    await click(tester, find.text('Next level'));
    expect(find.text('Level 2'), findsWidgets);
  });

  testWidgets('finished levels open the next one in setup', (tester) async {
    await store.completePuzzleLevel(WaterPuzzle.gameId, 1);
    await open(tester);
    await click(tester, find.text('Levels'));
    expect(find.text('1 of 999 done'), findsOneWidget);
    await click(tester, find.byIcon(Icons.chevron_right_rounded));
    expect(find.text('Level 2'), findsWidgets);
  });
}
