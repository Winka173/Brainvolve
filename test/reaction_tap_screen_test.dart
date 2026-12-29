import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/games/speed/reaction_tap_rules.dart';
import 'package:cognivia/games/speed/reaction_tap_screen.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late MemorySqlStore store;
  setUp(() => store = MemorySqlStore(NativeDatabase.memory()));
  tearDown(() => store.close());
  Future<void> open(
    WidgetTester tester,
    Duration Function() now, {
    Locale locale = const Locale('en'),
  }) async {
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpWidget(
      MaterialApp(
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: ReactionTapScreen(initialSeed: 25, store: store, now: now),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, String caption) async {
    final finder = find.text(caption);
    await tester.ensureVisible(finder);
    await tester.pump();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  testWidgets(
    'early touch is graded once and keyboard timing begins at the cue frame',
    (tester) async {
      var now = Duration.zero;
      await open(tester, () => now);
      await tap(tester, 'Start session');
      await tap(tester, 'Begin trial');
      await tap(tester, 'Wait for the signal');
      expect(find.text('False start'), findsWidgets);
      await tap(tester, 'Next round');
      await tap(tester, 'Begin trial');
      final delay = ReactionPlan(
        seed: 25,
        tier: ReactionTier.starter,
      ).delay(1, attempt: 0);
      now += delay;
      await tester.pump(delay);
      expect(find.text('Tap now'), findsOneWidget);
      now += const Duration(milliseconds: 285);
      await tester.pump(const Duration(milliseconds: 285));
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Response in 285 ms'), findsWidgets);
      expect(find.text('2/8'), findsOneWidget);
    },
  );

  testWidgets(
    'focus loss cancels a visible trial and repeats with a new wait',
    (tester) async {
      var now = Duration.zero;
      await open(tester, () => now);
      await tap(tester, 'Start session');
      await tap(tester, 'Begin trial');
      final plan = ReactionPlan(seed: 25, tier: ReactionTier.starter);
      var delay = plan.delay(0, attempt: 0);
      now += delay;
      await tester.pump(delay);
      expect(find.text('Tap now'), findsOneWidget);
      now += const Duration(milliseconds: 120);
      await tester.pump(const Duration(milliseconds: 120));
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pumpAndSettle();
      expect(find.text('Session paused'), findsOneWidget);
      expect(find.text('Tap now'), findsNothing);
      final interrupted = (await store.activeReaction())!;
      expect(interrupted.revision, 0);
      expect(interrupted.activeMs, delay.inMilliseconds + 120);
      now += const Duration(seconds: 8);
      await tester.pump(const Duration(seconds: 8));
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tap(tester, 'Resume');
      expect(find.text('Start this trial again'), findsOneWidget);
      expect(find.text('1/8'), findsOneWidget);
      await tap(tester, 'Begin trial');
      delay = plan.delay(0, attempt: 1);
      now += delay;
      await tester.pump(delay);
      now += plan.tier.window;
      await tester.pump(plan.tier.window);
      await tester.pumpAndSettle();
      expect(find.text('Response window ended'), findsWidgets);
      final expired = (await store.activeReaction())!;
      expect(expired.revision, 1);
      expect(expired.replay().median, isNull);
      expect(
        expired.activeMs,
        interrupted.activeMs! +
            delay.inMilliseconds +
            plan.tier.window.inMilliseconds,
      );
    },
  );

  testWidgets(
    'localized practice presents a shape and no response deadline at 200% text',
    (tester) async {
      var now = Duration.zero;
      await tester.binding.setSurfaceSize(const Size(345, 770));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await open(tester, () => now, locale: const Locale('vi'));
      final copy = lookupAppLocalizations(const Locale('vi'));
      await tap(tester, copy.tutorial);
      await tap(tester, copy.reactionBegin);
      final delay = ReactionPlan(
        seed: 25,
        tier: ReactionTier.starter,
      ).delay(0, attempt: 0);
      now += delay;
      await tester.pump(delay);
      now += const Duration(seconds: 12);
      await tester.pump(const Duration(seconds: 12));
      expect(find.text(copy.reactionGo), findsOneWidget);
      expect(find.byIcon(Icons.play_arrow_rounded), findsOneWidget);
      await tap(tester, copy.reactionGo);
      expect(find.text(copy.reactionHit(12000)), findsWidgets);
      expect(tester.takeException(), isNull);
    },
  );
}
