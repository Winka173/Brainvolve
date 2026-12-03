import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/games/math/estimation_screen.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Vietnamese at 200% contrasts the chosen and closest estimates', (
    tester,
  ) async {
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
        home: EstimationScreen(initialSeed: 61, store: store),
      ),
    );
    await tester.pumpAndSettle();
    await _tap(tester, find.text(copy.tutorial));
    expect(
      find.bySemanticsLabel(copy.estimationExpression('286', '+', '426')),
      findsOneWidget,
    );
    await _tap(tester, find.bySemanticsLabel(copy.estimationOption('800')));
    expect(find.text(copy.estimationClosest('700')), findsOneWidget);
    expect(find.text(copy.estimationExact('712')), findsOneWidget);
    expect(
      find.bySemanticsLabel(copy.estimationOptionSelected('800')),
      findsOneWidget,
    );
    await _tap(tester, find.text(copy.sequenceNextRound));
    await _tap(tester, find.bySemanticsLabel(copy.estimationOption('4.200')));
    expect(find.text(copy.estimationClosest('4.200')), findsOneWidget);
    expect(find.text(copy.estimationExact('4.183')), findsOneWidget);
    await _tap(tester, find.text(copy.practiceDone));
    expect(await store.activeEstimation(), isNull);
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
