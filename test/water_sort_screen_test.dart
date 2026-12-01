import 'package:cognivia/core/storage/memory_sql_store.dart';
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
  Future<void> open(
    WidgetTester tester, [
    Locale locale = const Locale('en'),
  ]) async {
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpWidget(
      MaterialApp(
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: WaterSortScreen(initialSeed: 2, store: store),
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

  testWidgets(
    'scored path rejects illegal pours and preserves safe moves after pause',
    (tester) async {
      await open(tester);
      await click(tester, find.text('Start puzzle'));
      final puzzle = WaterPuzzle.generate(seed: 2, tier: WaterTier.starter);
      final first = puzzle.solution.first;
      final illegal = List.generate(puzzle.start.tubes.length, (index) => index)
          .firstWhere(
            (index) =>
                index != first.from &&
                puzzle.start.pourAmount((from: first.from, to: index)) == 0,
          );
      await click(tester, tube(first.from));
      await click(tester, tube(illegal));
      expect(find.text('Pours: 0'), findsOneWidget);
      expect(
        find.text(
          'Choose an empty tube or one with a matching top layer and room.',
        ),
        findsOneWidget,
      );
      await click(tester, tube(first.to));
      expect(find.text('Pours: 1'), findsOneWidget);
      await click(tester, find.text('Undo pour'));
      expect(find.text('Pours: 1'), findsOneWidget);
      await tester.tap(find.byTooltip('Pause'));
      await tester.pumpAndSettle();
      expect(tube(first.from), findsNothing);
      await click(tester, find.text('Resume'));
      for (final move in puzzle.solution) {
        await click(tester, tube(move.from));
        await click(tester, tube(move.to));
      }
      await click(tester, find.text('See results'));
      expect(find.text('98 / 100'), findsOneWidget);
    },
  );

  testWidgets(
    'Vietnamese advanced layout uses labels and shape cues at 200% text',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(345, 770));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final handle = tester.ensureSemantics();
      await open(tester, const Locale('vi'));
      final copy = lookupAppLocalizations(const Locale('vi'));
      await click(tester, find.text(copy.advanced));
      await click(tester, find.text(copy.logicStart));
      expect(find.bySemanticsLabel(RegExp(r'^Ống 1:')), findsOneWidget);
      await tester.ensureVisible(tube(6));
      await tester.pumpAndSettle();
      expect(tube(6), findsOneWidget);
      expect(tester.takeException(), isNull);
      handle.dispose();
    },
  );
}
