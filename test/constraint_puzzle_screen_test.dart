import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/games/logic/constraint_puzzle_screen.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'Vietnamese large text exposes each occupied slot and violated clue',
    (tester) async {
      final semantics = tester.ensureSemantics();
      final store = MemorySqlStore(NativeDatabase.memory());
      addTearDown(store.close);
      await tester.binding.setSurfaceSize(const Size(320, 790));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      const locale = Locale('vi');
      final copy = lookupAppLocalizations(locale);
      await tester.pumpWidget(
        MaterialApp(
          locale: locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: ConstraintPuzzleScreen(initialSeed: 61, store: store),
        ),
      );
      await tester.pumpAndSettle();
      await _tap(tester, find.text(copy.tutorial));
      final check = find.widgetWithText(
        FilledButton,
        copy.constraintPuzzleCheck,
      );
      expect(tester.widget<FilledButton>(check).onPressed, isNull);
      for (final (item, slot) in [('A', 1), ('B', 2), ('C', 3), ('D', 4)]) {
        await _tap(
          tester,
          find.bySemanticsLabel(copy.constraintPuzzleTile(item)),
        );
        await _tap(
          tester,
          find.bySemanticsLabel(copy.constraintPuzzleEmpty(slot)),
        );
        expect(
          find.bySemanticsLabel(copy.constraintPuzzleOccupied(slot, item)),
          findsOneWidget,
        );
      }
      await _tap(tester, check);
      expect(find.text(copy.constraintPuzzleGrade(2, 4)), findsOneWidget);
      expect(
        find.text(
          copy.constraintPuzzleViolated(
            copy.constraintPuzzleJustBefore('B', 'A'),
          ),
        ),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel(copy.constraintPuzzleOccupied(1, 'B')),
        findsOneWidget,
      );
      await _tap(tester, find.text(copy.practiceDone));
      expect(await store.activeConstraintPuzzle(), isNull);
      expect(tester.takeException(), isNull);
      semantics.dispose();
    },
  );
}

Future<void> _tap(WidgetTester tester, Finder control) async {
  await tester.ensureVisible(control);
  await tester.tap(control);
  await tester.pumpAndSettle();
}
