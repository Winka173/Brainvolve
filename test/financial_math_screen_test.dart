import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/games/math/financial_math_screen.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/shown.dart';

void main() {
  testWidgets(
    'Vietnamese at 200% preserves a decimal comma and explains the half-cent',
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
          home: FinancialMathScreen(initialSeed: 61, store: store),
        ),
      );
      await tester.pumpAndSettle();
      await _tap(tester, find.text(copy.tutorial));
      expect(
        shown(copy.financialMathPrice(copy.financialMathMoney('19,99'))),
        findsWidgets,
      );
      for (final key in [
        LogicalKeyboardKey.digit1,
        LogicalKeyboardKey.digit0,
        LogicalKeyboardKey.comma,
        LogicalKeyboardKey.digit0,
        LogicalKeyboardKey.digit1,
      ]) {
        await tester.sendKeyEvent(key);
      }
      await tester.pumpAndSettle();
      expect(shown(copy.financialMathDraft('10,01')), findsWidgets);
      await _tap(tester, find.text(copy.financialMathCheck));
      expect(
        shown(copy.financialMathAnswer(copy.financialMathMoney('10,00'))),
        findsWidgets,
      );
      expect(shown(copy.financialMathExact('1999/200')), findsWidgets);
      await _tap(tester, find.text(copy.sequenceNextRound));
      expect(
        shown(copy.financialMathBudgetAmount(copy.financialMathMoney('85,00'))),
        findsWidgets,
      );
      expect(await store.activeFinancialMath(), isNull);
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
