import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/games/math/math_matrix_screen.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'Vietnamese at 200% reads row, column, edited value and cell correction',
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
          home: MathMatrixScreen(initialSeed: 61, store: store),
        ),
      );
      await tester.pumpAndSettle();
      await _tap(tester, find.text(copy.tutorial));
      expect(
        find.bySemanticsLabel(copy.mathMatrixRowSum(1, '11')),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel(copy.mathMatrixColumnSum(1, '12')),
        findsOneWidget,
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.digit1);
      await tester.sendKeyEvent(LogicalKeyboardKey.digit5);
      await tester.pumpAndSettle();
      expect(find.text(copy.mathMatrixDraft(1, 1, '15')), findsOneWidget);
      await _tap(
        tester,
        find.bySemanticsLabel(copy.mathMatrixCell(1, 2, copy.mathMatrixBlank)),
      );
      await _tap(tester, find.text('6'));
      await _tap(
        tester,
        find.bySemanticsLabel(copy.mathMatrixCell(2, 2, copy.mathMatrixBlank)),
      );
      await _tap(tester, find.text('1'));
      await _tap(tester, find.text(copy.mathMatrixCheck));
      expect(
        find.text(copy.mathMatrixCorrection(1, 1, '15', '3')),
        findsOneWidget,
      );
      await _tap(tester, find.text(copy.practiceDone));
      expect(await store.activeMathMatrix(), isNull);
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
