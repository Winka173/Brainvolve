import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/games/math/number_balance_screen.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Vietnamese at 200% compares each evaluated pan', (tester) async {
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
        home: NumberBalanceScreen(initialSeed: 61, store: store),
      ),
    );
    await tester.pumpAndSettle();
    await _tap(tester, find.text(copy.tutorial));
    expect(
      find.bySemanticsLabel(
        copy.numberBalancePan(
          copy.numberBalanceLeftSide,
          '8 + ${copy.numberBalanceBlank}',
        ),
      ),
      findsOneWidget,
    );
    await _tap(tester, find.bySemanticsLabel(copy.numberBalanceTile(4)));
    expect(
      find.bySemanticsLabel(copy.numberBalanceUsed(4, copy.numberBalanceLeft)),
      findsOneWidget,
    );
    await _tap(tester, find.bySemanticsLabel(copy.numberBalanceTile(3)));
    await _tap(tester, find.text(copy.numberBalanceCheck));
    expect(find.text(copy.numberBalanceTotals(12, 8)), findsOneWidget);
    expect(find.text(copy.numberBalanceAnswer(4, 5, 12)), findsOneWidget);
    await _tap(tester, find.text(copy.practiceDone));
    expect(await store.activeNumberBalance(), isNull);
    expect(tester.takeException(), isNull);
    semantics.dispose();
  });
}

Future<void> _tap(WidgetTester tester, Finder control) async {
  if (control.evaluate().isEmpty) await tester.scrollUntilVisible(control, 210);
  await tester.ensureVisible(control);
  await tester.tap(control);
  await tester.pumpAndSettle();
}
