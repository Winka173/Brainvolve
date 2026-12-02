import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/games/memory/reverse_sequence_screen.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'large Vietnamese practice plays each cue and verifies reverse order',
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
          home: ReverseSequenceScreen(initialSeed: 61, store: store),
        ),
      );
      await tester.pumpAndSettle();
      await _tap(tester, find.text(copy.tutorial));
      for (final digit in [2, 4, 2, 5]) {
        expect(
          find.bySemanticsLabel(copy.reverseSequenceDigit(digit)),
          findsOneWidget,
        );
        await tester.pump(const Duration(milliseconds: 1500));
        expect(
          find.bySemanticsLabel(copy.reverseSequenceDigit(digit)),
          findsNothing,
        );
        await tester.pump(const Duration(milliseconds: 300));
        await tester.pumpAndSettle();
      }
      expect(find.text(copy.reverseSequenceEnter), findsOneWidget);
      for (final digit in [5, 2, 4, 2]) {
        await _tap(tester, find.widgetWithText(OutlinedButton, '$digit'));
      }
      await _tap(tester, find.text(copy.reverseSequenceCheck));
      expect(find.text(copy.reverseSequenceGrade(4, 4)), findsOneWidget);
      expect(find.text(copy.reverseSequenceOriginal), findsOneWidget);
      expect(find.text(copy.reverseSequenceExpected), findsOneWidget);
      await _tap(tester, find.text(copy.practiceDone));
      expect(await store.activeReverseSequence(), isNull);
      expect(tester.takeException(), isNull);
    },
  );
}

Future<void> _tap(WidgetTester tester, Finder control) async {
  await tester.ensureVisible(control);
  await tester.tap(control);
  await tester.pumpAndSettle();
}
