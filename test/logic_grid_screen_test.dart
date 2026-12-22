import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/games/framework/play/play.dart';
import 'package:cognivia/games/logic/logic_grid_rules.dart';
import 'package:cognivia/games/logic/logic_grid_screen.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:drift/native.dart';

void main() {
  late MemorySqlStore store;
  setUp(() => store = MemorySqlStore(NativeDatabase.memory()));
  tearDown(() => store.close());
  Future<void> load(
    WidgetTester tester,
    Locale locale, {
    int Function()? elapsedMilliseconds,
  }) async {
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpWidget(
      MaterialApp(
        locale: locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: LogicGridScreen(
          initialSeed: 23,
          store: store,
          elapsedMilliseconds: elapsedMilliseconds,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> press(WidgetTester tester, String caption) async {
    final all = find.text(caption);
    final shown = all.hitTestable();
    final label = shown.evaluate().isEmpty ? all.first : shown.first;
    await tester.ensureVisible(label);
    await tester.pump();
    await tester.tap(label);
    await tester.pumpAndSettle();
  }

  Future<void> choose(
    WidgetTester tester,
    String field,
    int row,
    int value,
  ) async {
    for (final key in ['logic-$field-$row', 'logic-option-$value']) {
      final piece = find.byKey(ValueKey(key));
      await tester.ensureVisible(piece);
      await tester.pumpAndSettle();
      await tester.tap(piece);
      await tester.pumpAndSettle();
    }
  }

  testWidgets(
    'guided practice teaches each anchor and writes no result or XP',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(1100, 850));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await load(tester, const Locale('en'));
      await press(tester, 'Advanced');
      await press(tester, 'Practice with a guided puzzle');
      final puzzle = LogicPuzzle.generate(seed: 71, tier: LogicTier.starter);
      final anchor = puzzle.clues.first.left.index;
      final house = puzzle.solution.houses[anchor];
      final pet = puzzle.solution.pets[anchor];
      expect(find.textContaining('Use the clue to choose'), findsOneWidget);
      await choose(tester, 'house', anchor, (house + 1) % 3);
      expect(find.textContaining('That choice conflicts'), findsOneWidget);
      final petField = find.byKey(ValueKey('logic-pet-$anchor'));
      expect(tester.widget<PlayPiece>(petField).onTap, isNull);
      await choose(tester, 'house', anchor, house);
      expect(find.textContaining('Use the next clue'), findsOneWidget);
      await choose(tester, 'pet', anchor, pet);
      expect(find.textContaining('Use the remaining clues'), findsOneWidget);
      for (var row = 0; row < 3; row++) {
        if (row == anchor) continue;
        await choose(tester, 'house', row, puzzle.solution.houses[row]);
        await choose(tester, 'pet', row, puzzle.solution.pets[row]);
      }
      await press(tester, 'Check answer');
      expect(find.text('Practice puzzle solved'), findsOneWidget);
      expect(await store.latestLogicResult(), isNull);
      expect(await store.activeLogic(), isNull);
      expect((await store.loadTrainingProgress()).experience, 0);
      await press(tester, 'Done with practice');
      expect(
        tester
            .widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'Advanced'))
            .selected,
        isTrue,
      );
    },
  );

  testWidgets(
    'Logic Grid scores a partial answer, supports swaps, and starts a fresh puzzle after solving',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(1100, 850));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      var tick = 0;
      await load(tester, const Locale('en'), elapsedMilliseconds: () => tick);
      await press(tester, 'Standard');
      await press(tester, 'Start puzzle');
      final puzzle = LogicPuzzle.generate(seed: 23, tier: LogicTier.standard);
      for (var row = 0; row < 4; row++) {
        tick += 600;
        await choose(tester, 'house', row, puzzle.solution.houses[row]);
        final pet = puzzle.solution.pets[row == 0 ? 1 : (row == 1 ? 0 : row)];
        await choose(tester, 'pet', row, pet);
      }

      await tester.tap(find.byTooltip('Pause'));
      await tester.pumpAndSettle();
      expect((await store.activeLogic())!.activeMs, 2400);
      tick += 30000;
      await press(tester, 'Resume');
      tick += 300;
      await press(tester, 'Check answer');
      expect(find.text('6 of 8 correct · 75/100'), findsOneWidget);
      expect(
        tester.widget<PlayClues>(find.byType(PlayClues)).marks,
        contains(false),
      );
      tick += 15000;
      final correction = find.byKey(const ValueKey('logic-pet-0'));
      await tester.tap(correction);
      await tester.pumpAndSettle();
      tick += 400;
      await choose(tester, 'pet', 0, puzzle.solution.pets[0]);
      await press(tester, 'Check answer');
      expect(find.text('Puzzle solved · 100/100'), findsOneWidget);
      await press(tester, 'See results');
      expect((await store.latestLogicResult())!.activeMs, 3100);
      await press(tester, 'Next puzzle');
      expect(
        tester
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, 'Check answer'),
            )
            .onPressed,
        isNull,
      );
      expect(find.text('Puzzle solved · 100/100'), findsNothing);
    },
  );

  testWidgets(
    'Vietnamese board keeps all assignments available on a narrow large-text screen',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(345, 780));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await load(tester, const Locale('vi'));
      await press(tester, 'Nâng cao');
      await press(tester, 'Bắt đầu giải');
      expect(find.text('Gợi ý'), findsOneWidget);
      expect(find.byKey(const ValueKey('logic-pet-3')), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
