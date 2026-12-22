import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/games/math/division_master_screen.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/shown.dart';

void main() {
  testWidgets('Vietnamese at 200% enters and reviews quotient and remainder', (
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
        home: DivisionMasterScreen(initialSeed: 61, store: store),
      ),
    );
    await tester.pumpAndSettle();
    await _tap(tester, find.text(copy.tutorial));
    expect(
      find.bySemanticsLabel(copy.divisionMasterEquation(42, 7)),
      findsOneWidget,
    );
    expect(
      shown(
        copy.divisionMasterField(
          copy.divisionMasterRemainder,
          copy.divisionMasterEmpty,
        ),
      ),
      findsNothing,
    );
    await tester.sendKeyEvent(LogicalKeyboardKey.digit6);
    await tester.pumpAndSettle();
    await _tap(tester, find.text(copy.divisionMasterCheck));
    expect(shown(copy.divisionMasterExpectedQuotient(6)), findsWidgets);
    await _tap(tester, find.text(copy.sequenceNextRound));
    expect(
      find.bySemanticsLabel(copy.divisionMasterEquation(43, 7)),
      findsOneWidget,
    );
    await _tap(tester, find.text('6'));
    final remainder = copy.divisionMasterField(
      copy.divisionMasterRemainder,
      copy.divisionMasterEmpty,
    );
    await _tap(tester, find.bySemanticsLabel(remainder));
    await _tap(tester, find.text('7'));
    await _tap(tester, find.text(copy.divisionMasterCheck));
    expect(shown(copy.divisionMasterPair(6, 1)), findsWidgets);
    expect(shown(copy.divisionMasterWrongBoth(6, 7)), findsWidgets);
    expect(shown(copy.divisionMasterPolicy(7)), findsWidgets);
    await _tap(tester, find.text(copy.sequenceNextRound));
    expect(
      find.bySemanticsLabel(copy.divisionMasterEquation(4, 9)),
      findsOneWidget,
    );
    await _tap(tester, find.text('0'));
    await _tap(tester, find.bySemanticsLabel(remainder));
    await _tap(tester, find.text('4'));
    await _tap(tester, find.text(copy.divisionMasterCheck));
    expect(shown(copy.divisionMasterPair(0, 4)), findsWidgets);
    await _tap(tester, find.text(copy.practiceDone));
    expect(await store.activeDivisionMaster(), isNull);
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
