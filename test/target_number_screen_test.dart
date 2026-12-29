import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/games/math/target_number_screen.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/shown.dart';

void main() {
  testWidgets(
    'Vietnamese at 200% identifies the target, operand order and exact alternative',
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
          home: TargetNumberScreen(initialSeed: 61, store: store),
        ),
      );
      await tester.pumpAndSettle();
      await _tap(tester, find.text(copy.tutorial));
      expect(shown(copy.targetNumberGoal('9')), findsWidgets);
      await _tap(
        tester,
        find.bySemanticsLabel(copy.targetNumberOperand(2, '8')),
      );
      expect(
        find.bySemanticsLabel(
          copy.targetNumberSelected(copy.targetNumberOperand(2, '8'), 1),
        ),
        findsOneWidget,
      );
      await _tap(
        tester,
        find.bySemanticsLabel(copy.targetNumberOperand(1, '3')),
      );
      expect(shown(copy.targetNumberChooseOperation('8', '3')), findsWidgets);
      await _tap(tester, find.bySemanticsLabel(copy.targetNumberAdd));
      await _tap(
        tester,
        find.bySemanticsLabel(copy.targetNumberOperand(3, '4')),
      );
      await _tap(
        tester,
        find.bySemanticsLabel(copy.targetNumberOperand(4, '2')),
      );
      await _tap(tester, find.bySemanticsLabel(copy.targetNumberSubtract));
      await _tap(
        tester,
        find.bySemanticsLabel(copy.targetNumberOperand(2, '11')),
      );
      await _tap(
        tester,
        find.bySemanticsLabel(copy.targetNumberOperand(3, '2')),
      );
      await _tap(tester, find.bySemanticsLabel(copy.targetNumberSubtract));
      await _tap(tester, find.text(copy.targetNumberCheck));
      expect(shown(copy.targetNumberHit('9')), findsWidgets);
      expect(shown('((8 + 3) − (4 − 2)) = 9'), findsWidgets);
      await _tap(tester, find.text(copy.practiceDone));
      expect(await store.activeTargetNumber(), isNull);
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
