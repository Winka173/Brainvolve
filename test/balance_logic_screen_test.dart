import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/games/logic/balance_logic_screen.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'Vietnamese 200% presents both pans and explains a wrong weight',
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
          home: BalanceLogicScreen(initialSeed: 61, store: store),
        ),
      );
      await tester.pumpAndSettle();
      await _tap(tester, find.text(copy.tutorial));
      expect(
        find.bySemanticsLabel(
          copy.balanceLogicEquation('A', copy.balanceLogicUnits(3)),
        ),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel(
          copy.balanceLogicEquation('A + ${copy.balanceLogicUnits(2)}', 'B'),
        ),
        findsOneWidget,
      );
      await _tap(tester, find.bySemanticsLabel(copy.balanceLogicUnits(4)));
      expect(
        find.text(copy.balanceLogicExpected('B', copy.balanceLogicUnits(5))),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel(
          RegExp(
            RegExp.escape(copy.balanceLogicVerified(copy.balanceLogicUnits(5))),
          ),
        ),
        findsOneWidget,
      );
      await _tap(tester, find.text(copy.practiceDone));
      expect(await store.activeBalanceLogic(), isNull);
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
