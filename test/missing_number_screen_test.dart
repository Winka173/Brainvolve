import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/games/math/missing_number_screen.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/shown.dart';

void main() {
  testWidgets(
    'Vietnamese at 200% accepts negative keyboard input and shows exact substitution',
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
          home: MissingNumberScreen(initialSeed: 61, store: store),
        ),
      );
      await tester.pumpAndSettle();
      await _tap(tester, find.text(copy.tutorial));
      await _tap(tester, find.text('7'));
      await _tap(tester, find.text(copy.missingNumberCheck));
      expect(shown(copy.missingNumberSolved('7')), findsWidgets);
      await _tap(tester, find.text(copy.sequenceNextRound));
      await _tap(tester, find.text('6'));
      await _tap(tester, find.text(copy.missingNumberCheck));
      await _tap(tester, find.text(copy.sequenceNextRound));
      await tester.sendKeyEvent(LogicalKeyboardKey.minus);
      await tester.sendKeyEvent(LogicalKeyboardKey.digit3);
      await tester.pumpAndSettle();
      expect(shown(copy.missingNumberDraft('−3')), findsWidgets);
      await _tap(tester, find.text(copy.missingNumberCheck));
      expect(shown(copy.missingNumberSolved('−2')), findsWidgets);
      expect(shown('(6 + (−2)) × 3 = 12'), findsWidgets);
      await _tap(tester, find.text(copy.practiceDone));
      expect(await store.activeMissingNumber(), isNull);
      expect(tester.takeException(), isNull);
      semantics.dispose();
    },
  );
}

Future<void> _tap(WidgetTester tester, Finder control) async {
  if (control.evaluate().isEmpty) await tester.scrollUntilVisible(control, 210);
  await tester.ensureVisible(control);
  await tester.tap(control);
  await tester.pumpAndSettle();
}
