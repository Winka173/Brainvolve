import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/games/logic/deduction_cards_screen.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'Vietnamese 200% shows the real survivors after a mistaken elimination',
    (tester) async {
      final semantics = tester.ensureSemantics();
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
          home: DeductionCardsScreen(initialSeed: 61, store: store),
        ),
      );
      await tester.pumpAndSettle();
      await _tap(tester, find.text(copy.tutorial));
      final check = find.widgetWithText(FilledButton, copy.deductionCardsCheck);
      expect(tester.widget<FilledButton>(check).onPressed, isNull);
      String traits(int count, String shape) => copy.deductionCardsTraits(
        count,
        shape,
        copy.memoryMatrixOutline,
        copy.deductionCardsSingle,
      );
      final target = traits(1, copy.dualMemoryCircle);
      final decoy = traits(2, copy.dualMemoryCircle);
      await _tap(
        tester,
        find.bySemanticsLabel(
          copy.deductionCardsCard(1, traits(1, copy.dualMemorySquare)),
        ),
      );
      await _tap(
        tester,
        find.bySemanticsLabel(copy.deductionCardsCard(3, target)),
      );
      await _tap(tester, check);
      expect(find.text(copy.deductionCardsGrade(2, 4)), findsOneWidget);
      expect(
        find.bySemanticsLabel(RegExp(copy.deductionCardsShouldKeep)),
        findsOneWidget,
      );
      await _tap(tester, find.text(copy.deductionCardsNext));
      expect(
        find.bySemanticsLabel(copy.deductionCardsCard(3, target)),
        findsOneWidget,
      );
      await _tap(
        tester,
        find.bySemanticsLabel(copy.deductionCardsCard(2, decoy)),
      );
      await _tap(tester, check);
      expect(find.text(copy.deductionCardsGrade(2, 2)), findsOneWidget);
      expect(find.text(copy.deductionCardsTarget(target)), findsOneWidget);
      await _tap(tester, find.text(copy.practiceDone));
      expect(await store.activeDeductionCards(), isNull);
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
