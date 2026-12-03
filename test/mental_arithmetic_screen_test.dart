import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/games/math/mental_arithmetic_screen.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'Vietnamese at 200% keeps cues separate and shows all exact review steps',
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
          home: MentalArithmeticScreen(initialSeed: 61, store: store),
        ),
      );
      await tester.pumpAndSettle();
      await _tap(tester, find.text(copy.tutorial));
      expect(find.text(copy.mentalArithmeticOpening('7')), findsOneWidget);
      await _tap(tester, find.text(copy.mentalArithmeticNext));
      expect(find.text(copy.mentalArithmeticAdd(5)), findsOneWidget);
      expect(find.text(copy.mentalArithmeticOpening('7')), findsNothing);
      await _tap(tester, find.text(copy.mentalArithmeticNext));
      expect(find.text(copy.mentalArithmeticMultiply(3)), findsOneWidget);
      expect(find.text(copy.mentalArithmeticAdd(5)), findsNothing);
      await _tap(tester, find.text(copy.mentalArithmeticNext));
      await _tap(tester, find.text(copy.mentalArithmeticAnswerNow));
      for (final key in [
        LogicalKeyboardKey.digit1,
        LogicalKeyboardKey.digit8,
      ]) {
        await tester.sendKeyEvent(key);
      }
      await tester.pumpAndSettle();
      await _tap(tester, find.text(copy.mentalArithmeticCheck));
      expect(
        find.text(copy.mentalArithmeticReviewStep(3, '36', '÷', 2, '18')),
        findsOneWidget,
      );
      await _tap(tester, find.text(copy.sequenceNextRound));
      for (var step = 0; step < 3; step++) {
        await _tap(tester, find.text(copy.mentalArithmeticNext));
      }
      await _tap(tester, find.text(copy.mentalArithmeticAnswerNow));
      for (final key in [
        LogicalKeyboardKey.minus,
        LogicalKeyboardKey.digit1,
        LogicalKeyboardKey.digit3,
      ]) {
        await tester.sendKeyEvent(key);
      }
      await tester.pumpAndSettle();
      await _tap(tester, find.text(copy.mentalArithmeticCheck));
      expect(find.text(copy.mentalArithmeticAnswer('−13')), findsOneWidget);
      await _tap(tester, find.text(copy.practiceDone));
      expect(await store.activeMentalArithmetic(), isNull);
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
