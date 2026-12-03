import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/games/math/ratio_puzzle_screen.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'Vietnamese at 200% supports exact fraction input and independent split fields',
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
          home: RatioPuzzleScreen(initialSeed: 61, store: store),
        ),
      );
      await tester.pumpAndSettle();
      await _tap(tester, find.text(copy.tutorial));
      for (final key in [
        LogicalKeyboardKey.digit3,
        LogicalKeyboardKey.digit0,
        LogicalKeyboardKey.slash,
        LogicalKeyboardKey.digit4,
      ]) {
        await tester.sendKeyEvent(key);
      }
      await tester.pumpAndSettle();
      expect(
        find.text(copy.ratioPuzzleDraft(copy.ratioPuzzleMissing, '30/4')),
        findsOneWidget,
      );
      await _tap(tester, find.text(copy.ratioPuzzleCheck));
      expect(
        find.text(
          copy.ratioPuzzleAnswer(copy.ratioPuzzleMissing, '15/2', '30/4'),
        ),
        findsOneWidget,
      );
      await _tap(tester, find.text(copy.sequenceNextRound));
      await _tap(tester, find.text('6'));
      await _tap(
        tester,
        find.text(
          copy.ratioPuzzleDraft(
            copy.ratioPuzzleSecondShare,
            copy.ratioPuzzleBlank,
          ),
        ),
      );
      await _tap(tester, find.text('9'));
      await _tap(tester, find.text(copy.ratioPuzzleCheck));
      expect(
        find.text(copy.ratioPuzzleAnswer(copy.ratioPuzzleFirstShare, '6', '6')),
        findsOneWidget,
      );
      expect(
        find.text(
          copy.ratioPuzzleAnswer(copy.ratioPuzzleSecondShare, '9', '9'),
        ),
        findsOneWidget,
      );
      await _tap(tester, find.text(copy.practiceDone));
      expect(await store.activeRatioPuzzle(), isNull);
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
