import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/games/attention/moving_target_screen.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'Vietnamese reduced motion at 200% presents steps and selection',
    (tester) async {
      final semantics = tester.ensureSemantics();
      final store = MemorySqlStore(NativeDatabase.memory());
      addTearDown(store.close);
      await tester.binding.setSurfaceSize(const Size(320, 800));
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
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: true),
            child: child!,
          ),
          home: MovingTargetScreen(initialSeed: 61, store: store),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<ChoiceChip>(
              find.widgetWithText(ChoiceChip, copy.movingTargetSteps),
            )
            .selected,
        isTrue,
      );
      await _tap(tester, find.text(copy.tutorial));
      expect(find.text(copy.movingTargetMarked('B1')), findsOneWidget);
      await _tap(tester, find.text(copy.movingTargetStart));
      expect(find.text(copy.movingTargetMarked('B1')), findsNothing);
      for (var step = 1; step <= 5; step++) {
        await _tap(tester, find.text(copy.movingTargetNextSwap));
        expect(
          find.text(copy.movingTargetSwapHeading(step, 5)),
          findsOneWidget,
        );
      }
      await _tap(
        tester,
        find.widgetWithText(FilledButton, copy.movingTargetChoose),
      );
      await _tap(tester, find.bySemanticsLabel(copy.movingTargetSlot('C1')));
      await _tap(tester, find.text(copy.movingTargetCheck));
      expect(find.text(copy.movingTargetGrade(1, 1)), findsOneWidget);
      expect(
        find.bySemanticsLabel(
          copy.movingTargetReviewedSlot('C1', copy.movingTargetMatched),
        ),
        findsOneWidget,
      );
      expect(await store.activeMovingTarget(), isNull);
      expect(tester.takeException(), isNull);
      semantics.dispose();
    },
  );

  testWidgets(
    'continuous mode hides markers before animating and waits for completion',
    (tester) async {
      final store = MemorySqlStore(NativeDatabase.memory());
      addTearDown(store.close);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      final copy = lookupAppLocalizations(const Locale('en'));
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: MovingTargetScreen(initialSeed: 61, store: store),
        ),
      );
      await tester.pumpAndSettle();
      await _tap(
        tester,
        find.widgetWithText(ChoiceChip, copy.movingTargetMotion),
      );
      await _tap(tester, find.text(copy.tutorial));
      final start = find.text(copy.movingTargetStart);
      await tester.ensureVisible(start);
      await tester.tap(start);
      await tester.pump();
      expect(find.text(copy.movingTargetMarked('B1')), findsNothing);
      expect(find.text(copy.movingTargetTrack), findsOneWidget);
      final choose = find.widgetWithText(FilledButton, copy.movingTargetChoose);
      expect(tester.widget<FilledButton>(choose).onPressed, isNull);
      await tester.pump(const Duration(milliseconds: 1000));
      expect(tester.widget<FilledButton>(choose).onPressed, isNull);
      await tester.pump(const Duration(milliseconds: 2500));
      await tester.pumpAndSettle();
      // The choice opens by itself once everything has stopped.
      expect(find.text(copy.movingTargetSelected(0, 1)), findsOneWidget);
      expect(
        find.bySemanticsLabel(copy.movingTargetSlot('A1')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );
}

Future<void> _tap(WidgetTester tester, Finder control) async {
  if (control.evaluate().isEmpty) await tester.scrollUntilVisible(control, 220);
  await tester.ensureVisible(control);
  await tester.tap(control);
  await tester.pumpAndSettle();
}
