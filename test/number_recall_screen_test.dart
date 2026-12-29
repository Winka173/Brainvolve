import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/games/framework/play/play.dart';
import 'package:cognivia/games/memory/number_recall_screen.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'narrow Vietnamese practice hides the cue and preserves zero and a paused draft',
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
          home: NumberRecallScreen(initialSeed: 61, store: store),
        ),
      );
      await tester.pumpAndSettle();
      await _tap(tester, find.text(copy.tutorial));
      expect(find.bySemanticsLabel('Các chữ số 0 4, 7 2'), findsOneWidget);
      await tester.pump(const Duration(seconds: 3));
      expect(find.byType(PlayPad), findsNothing);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 15));
      expect(find.bySemanticsLabel('Các chữ số 0 4, 7 2'), findsNothing);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await _tap(tester, find.text(copy.resume));
      expect(find.bySemanticsLabel('Các chữ số 0 4, 7 2'), findsOneWidget);
      await tester.pump(const Duration(seconds: 6));
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('Các chữ số 0 4, 7 2'), findsNothing);
      expect(find.text(copy.numberRecallEnter), findsOneWidget);
      Future<void> type(String digits) async {
        for (final digit in digits.split('')) {
          await _tap(
            tester,
            find.descendant(
              of: find.byType(PlayPad),
              matching: find.text(digit),
            ),
          );
        }
      }

      await type('04');
      final check = find.widgetWithText(FilledButton, copy.numberRecallCheck);
      expect(tester.widget<FilledButton>(check).onPressed, isNull);
      await _tap(tester, find.byTooltip(copy.pause));
      await _tap(tester, find.text(copy.resume));
      expect(find.text('04'), findsOneWidget);
      await type('72');
      expect(find.text('0472'), findsOneWidget);
      await _tap(tester, check);
      expect(find.text(copy.numberRecallGrade(4, 4)), findsOneWidget);
      expect(find.text(copy.numberRecallEntered('04 · 72')), findsOneWidget);
      await _tap(tester, find.text(copy.practiceDone));
      expect(await store.activeNumberRecall(), isNull);
      expect(tester.takeException(), isNull);
    },
  );
}

Future<void> _tap(WidgetTester tester, Finder control) async {
  await tester.ensureVisible(control);
  await tester.tap(control);
  await tester.pumpAndSettle();
}
