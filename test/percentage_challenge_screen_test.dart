import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/games/math/percentage_challenge_screen.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'Vietnamese at 200% enters a decimal comma and reviews the midpoint',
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
          home: PercentageChallengeScreen(initialSeed: 61, store: store),
        ),
      );
      await tester.pumpAndSettle();
      await _tap(tester, find.text(copy.tutorial));
      await _tap(tester, find.text('1'));
      await _tap(tester, find.text('8'));
      await _tap(tester, find.text(copy.percentageChallengeCheck));
      expect(find.text(copy.percentageChallengeAnswer('18')), findsOneWidget);
      await _tap(tester, find.text(copy.sequenceNextRound));
      for (final key in [
        LogicalKeyboardKey.digit3,
        LogicalKeyboardKey.comma,
        LogicalKeyboardKey.digit1,
        LogicalKeyboardKey.digit3,
      ]) {
        await tester.sendKeyEvent(key);
      }
      await tester.pumpAndSettle();
      expect(find.text(copy.percentageChallengeDraft('3,13%')), findsOneWidget);
      await _tap(tester, find.text(copy.percentageChallengeCheck));
      expect(
        find.text(copy.percentageChallengeAnswer('3,13%')),
        findsOneWidget,
      );
      expect(find.text('1 ÷ 32 × 100 = 25/8'), findsOneWidget);
      await _tap(tester, find.text(copy.sequenceNextRound));
      await _tap(tester, find.text('9'));
      await _tap(tester, find.text('0'));
      await _tap(tester, find.text(copy.percentageChallengeCheck));
      expect(find.text(copy.percentageChallengeAnswer('90')), findsOneWidget);
      await _tap(tester, find.text(copy.practiceDone));
      expect(await store.activePercentageChallenge(), isNull);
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
