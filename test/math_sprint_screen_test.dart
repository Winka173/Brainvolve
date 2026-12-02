import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/games/math/math_sprint_screen.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'Vietnamese 200% records mixed calculations without manual advancement',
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
          home: MathSprintScreen(initialSeed: 61, store: store),
        ),
      );
      await tester.pumpAndSettle();
      await _tap(tester, find.text(copy.tutorial));
      await _tap(tester, find.text(copy.mathSprintStart));
      expect(find.text(copy.mathSprintPosition(1, 3)), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.digit1);
      await tester.sendKeyEvent(LogicalKeyboardKey.digit1);
      await tester.pumpAndSettle();
      expect(find.text(copy.mathSprintDraft('11')), findsOneWidget);
      await _tap(tester, find.text(copy.mathSprintSubmit));
      expect(find.text(copy.mathSprintPosition(2, 3)), findsOneWidget);
      expect(
        find.text(copy.mathSprintPrevious(copy.mathSprintCorrect)),
        findsOneWidget,
      );
      await _tap(tester, find.text('0'));
      await _tap(tester, find.text(copy.mathSprintSubmit));
      expect(find.text(copy.mathSprintPosition(3, 3)), findsOneWidget);
      expect(
        find.text(copy.mathSprintPrevious(copy.mathSprintWrong(0))),
        findsOneWidget,
      );
      await _tap(tester, find.text('7'));
      await _tap(tester, find.text(copy.mathSprintSubmit));
      expect(find.text(copy.mathSprintSummary(2, 3, 1, 0)), findsOneWidget);
      expect(
        find.text(copy.mathSprintReview('21 − 8', 13, copy.mathSprintWrong(0))),
        findsOneWidget,
      );
      await _tap(tester, find.text(copy.practiceDone));
      expect(await store.activeMathSprint(), isNull);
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
