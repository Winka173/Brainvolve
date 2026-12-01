import 'package:cognivia/core/storage/memory_sql_store.dart';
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
  Future<void> load(WidgetTester tester, Locale locale) async {
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpWidget(
      MaterialApp(
        locale: locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: LogicGridScreen(initialSeed: 23, store: store),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> press(WidgetTester tester, String caption) async {
    final label = find.text(caption);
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
    final dropdown = find.byKey(ValueKey('logic-$field-$row'));
    tester.widget<DropdownButton<int>>(dropdown).onChanged!(value);
    await tester.pumpAndSettle();
  }

  testWidgets(
    'Logic Grid scores a partial answer, supports swaps, and starts a fresh puzzle after solving',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(1100, 850));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await load(tester, const Locale('en'));
      await press(tester, 'Standard');
      await press(tester, 'Start puzzle');
      final puzzle = LogicPuzzle.generate(seed: 23, tier: LogicTier.standard);
      for (var row = 0; row < 4; row++) {
        await choose(tester, 'house', row, puzzle.solution.houses[row]);
        final pet = puzzle.solution.pets[row == 0 ? 1 : (row == 1 ? 0 : row)];
        await choose(tester, 'pet', row, pet);
      }

      await tester.tap(find.byTooltip('Pause'));
      await tester.pumpAndSettle();
      await press(tester, 'Resume');
      await press(tester, 'Check answer');
      expect(find.text('6 of 8 correct · 75/100'), findsOneWidget);
      expect(find.byIcon(Icons.error_outline_rounded), findsWidgets);
      await choose(tester, 'pet', 0, puzzle.solution.pets[0]);
      await press(tester, 'Check answer');
      expect(find.text('Puzzle solved · 100/100'), findsOneWidget);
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
