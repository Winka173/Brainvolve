import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/games/framework/play/play.dart';
import 'package:cognivia/games/spatial/mental_rotation_rules.dart';
import 'package:cognivia/games/spatial/mental_rotation_screen.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late MemorySqlStore store;
  setUp(() => store = MemorySqlStore(NativeDatabase.memory()));
  tearDown(() => store.close());
  Future<void> open(
    WidgetTester tester, {
    Locale locale = const Locale('en'),
    bool reducedMotion = false,
    int Function()? elapsedMilliseconds,
  }) async {
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpWidget(
      MaterialApp(
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(disableAnimations: reducedMotion),
          child: child!,
        ),
        home: MentalRotationScreen(
          initialSeed: 23,
          store: store,
          elapsedMilliseconds: elapsedMilliseconds,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pump();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Finder option(int index) => find.byKey(ValueKey('pick-$index'));

  testWidgets(
    'measures decisions across pause and restart and excludes feedback',
    (tester) async {
      var elapsed = 0;
      await open(tester, elapsedMilliseconds: () => elapsed);
      await tap(tester, find.text('Try a practice round'));
      elapsed += 3000;
      await tap(tester, option(0));
      await tap(tester, find.text('Done with practice'));
      expect(await store.activeRotation(), isNull);
      await tap(tester, find.text('Start session'));
      elapsed += 900;
      await tap(tester, find.byTooltip('Pause'));
      expect((await store.activeRotation())!.activeMs, 900);
      elapsed += 10000;
      await tester.pumpWidget(const SizedBox.shrink());
      await open(tester, elapsedMilliseconds: () => elapsed);
      await tap(tester, find.text('Resume'));
      elapsed += 600;
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pumpAndSettle();
      expect((await store.activeRotation())!.activeMs, 1500);
      elapsed += 10000;
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tap(tester, find.text('Resume'));
      final run = RotationRun(seed: 23, tier: RotationTier.starter);
      while (!run.complete) {
        elapsed += 200;
        final index = run.puzzle.answerIndex;
        run.submit(index);
        await tap(tester, option(index));
      }
      expect(find.text('8/8'), findsOneWidget);
      expect((await store.latestRotationResult())!.activeMs, 3100);
    },
  );

  testWidgets(
    'tutorial shows the correct rotation with a static reduced-motion reveal',
    (tester) async {
      await open(tester, reducedMotion: true);
      await tap(tester, find.text('Try a practice round'));
      final puzzle = RotationPuzzle.generate(
        seed: 73,
        tier: RotationTier.starter,
      );
      final mirror = puzzle.options.indexWhere(
        (shape) =>
            shape.rotationClass == puzzle.reference.reflected().rotationClass,
      );
      await tap(tester, option(mirror));
      expect(
        find.bySemanticsLabel(RegExp('matches the reference')),
        findsOneWidget,
      );
      expect(find.textContaining('°'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(PlayStimulus),
          matching: find.byType(TweenAnimationBuilder<double>),
        ),
        findsNothing,
      );
      await tap(tester, find.text('Done with practice'));
      await tap(tester, find.text('Start session'));
      expect(find.text('1/8'), findsOneWidget);
    },
  );

  testWidgets(
    'pause hides the shapes, records a single click, and yields an exact score',
    (tester) async {
      await open(tester);
      await tap(tester, find.text('Start session'));
      await tester.tap(find.byTooltip('Pause'));
      await tester.pumpAndSettle();
      expect(option(0), findsNothing);
      await tap(tester, find.text('Resume'));
      final run = RotationRun(seed: 23, tier: RotationTier.starter);
      while (!run.complete) {
        final index = run.puzzle.answerIndex;
        run.submit(index);
        if (run.answered == 1) {
          final button = tester.widget<PlayPiece>(option(index));
          button.onTap!();
          button.onTap!();
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 200));
          expect(find.byType(TweenAnimationBuilder<double>), findsWidgets);
          expect(find.text('1/8'), findsOneWidget);
          await tester.pumpAndSettle();
        } else {
          await tap(tester, option(index));
        }
      }
      expect(find.text('8/8'), findsOneWidget);
      expect(find.text('8 of 8 shapes matched'), findsOneWidget);
    },
  );

  testWidgets(
    'Vietnamese shape descriptions and all advanced choices survive 200% text',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(345, 770));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final handle = tester.ensureSemantics();
      await open(tester, locale: const Locale('vi'));
      final copy = lookupAppLocalizations(const Locale('vi'));
      await tap(tester, find.text(copy.advanced));
      await tap(tester, find.text(copy.start));
      expect(
        find.bySemanticsLabel(RegExp(r'Hình mẫu\. Hàng 1 có ô')),
        findsOneWidget,
      );
      await tester.ensureVisible(option(3));
      await tester.pumpAndSettle();
      expect(option(3), findsOneWidget);
      expect(tester.takeException(), isNull);
      handle.dispose();
    },
  );
}
