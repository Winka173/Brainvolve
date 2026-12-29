import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/games/memory/word_recall_screen.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/shown.dart';

void main() {
  testWidgets(
    'Vietnamese large text preserves accents through entry and review',
    (tester) async {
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
          home: WordRecallScreen(initialSeed: 61, store: store),
        ),
      );
      await tester.pumpAndSettle();
      await _tap(tester, copy.tutorial);
      expect(shown('thuyền'), findsWidgets);
      await _tap(tester, copy.wordRecallHide);
      expect(find.text('thuyền'), findsNothing);
      final begin = find.widgetWithText(FilledButton, copy.wordRecallStart);
      expect(tester.widget<FilledButton>(begin).onPressed, isNull);
      await tester.pump(const Duration(seconds: 1));
      await _tap(tester, copy.wordRecallStart);
      expect(find.text('thuyền'), findsNothing);
      final field = find.byType(TextField);
      await tester.enterText(field, 'me\u0300o');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(shown(copy.wordRecallSlots(1, 3)), findsWidgets);
      await tester.enterText(field, 'mèo');
      await _tap(tester, copy.wordRecallAdd);
      expect(shown(copy.wordRecallDuplicate), findsWidgets);
      await tester.enterText(field, 'hai từ');
      await _tap(tester, copy.wordRecallAdd);
      expect(shown(copy.wordRecallInvalid), findsWidgets);
      await tester.enterText(field, 'lua');
      await _tap(tester, copy.wordRecallAdd);
      await tester.enterText(field, 'thuyền');
      await _tap(tester, copy.wordRecallAdd);
      expect(shown(copy.wordRecallSlots(3, 3)), findsWidgets);
      await _tap(tester, copy.wordRecallGrade);
      expect(shown(copy.wordRecallCount(2, 3)), findsWidgets);
      expect(shown(copy.wordRecallMissed('lúa')), findsWidgets);
      expect(shown(copy.wordRecallRecalled('mèo')), findsWidgets);
      await _tap(tester, copy.practiceDone);
      expect(await store.activeWordRecall(), isNull);
      expect(tester.takeException(), isNull);
    },
  );
}

Future<void> _tap(WidgetTester tester, String label) async {
  final text = find.text(label);
  final control = text.evaluate().isEmpty ? find.bySemanticsLabel(label) : text;
  await tester.ensureVisible(control);
  await tester.tap(control);
  await tester.pumpAndSettle();
}
