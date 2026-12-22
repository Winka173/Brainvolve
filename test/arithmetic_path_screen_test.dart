import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/games/math/arithmetic_path_screen.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'Vietnamese at 200% names operations, rolls back value and explains the route',
    (tester) async {
      final semantics = tester.ensureSemantics();
      final store = MemorySqlStore(NativeDatabase.memory());
      addTearDown(store.close);
      await tester.binding.setSurfaceSize(const Size(320, 820));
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
          home: ArithmeticPathScreen(initialSeed: 61, store: store),
        ),
      );
      await tester.pumpAndSettle();
      await _tap(tester, find.text(copy.tutorial));
      expect(find.text(copy.arithmeticPathTarget('26')), findsOneWidget);
      final first = find.bySemanticsLabel(
        copy.arithmeticPathCell(1, 2, copy.arithmeticPathOperation('+', 2)),
      );
      await _tap(tester, first);
      expect(find.text(copy.arithmeticPathCurrent('10', 1, 6)), findsOneWidget);
      await _tap(tester, find.text(copy.arithmeticPathUndo));
      expect(find.text(copy.arithmeticPathCurrent('8', 0, 6)), findsOneWidget);
      for (final (row, column, description) in [
        (1, 2, copy.arithmeticPathOperation('+', 2)),
        (2, 2, copy.arithmeticPathOperation('+', 2)),
        (2, 3, copy.arithmeticPathOperation('+', 5)),
        (3, 3, copy.arithmeticPathOperation('+', 2)),
        (4, 3, copy.arithmeticPathOperation('+', 4)),
        (4, 4, copy.arithmeticPathFinishValue('+', 3)),
      ]) {
        await _tap(
          tester,
          find.bySemanticsLabel(
            copy.arithmeticPathCell(row, column, description),
          ),
        );
      }
      await _tap(tester, find.text(copy.arithmeticPathCheck));
      expect(find.text(copy.arithmeticPathHit), findsOneWidget);
      expect(
        find.bySemanticsLabel(
          RegExp(
            RegExp.escape(
              copy.arithmeticPathWorked(6, 4, 4, '23', '+', 3, '26'),
            ),
          ),
        ),
        findsOneWidget,
      );
      await _tap(tester, find.text(copy.practiceDone));
      expect(await store.activeArithmeticPath(), isNull);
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
