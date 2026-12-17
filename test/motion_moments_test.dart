import 'package:cognivia/app/today_card.dart';
import 'package:cognivia/core/design/mascot.dart';
import 'package:cognivia/core/design/moment_memory.dart';
import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/features/garden/garden_art.dart';
import 'package:cognivia/features/garden/garden_screen.dart';
import 'package:cognivia/features/journey/journey_screen.dart';
import 'package:cognivia/features/journey/training_progress.dart';
import 'package:cognivia/features/training/daily_training.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

final _copy = lookupAppLocalizations(const Locale('en'));

Widget _app(Widget home, {bool still = false}) => MaterialApp(
  navigatorObservers: [homeRouteObserver],
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(context).copyWith(disableAnimations: still),
    child: child!,
  ),
  home: home,
);

class _Progress implements TrainingProgressStore {
  _Progress(this.experience);
  final int experience;
  @override
  Future<TrainingProgress> loadTrainingProgress() async => TrainingProgress(
    experience: experience,
    creditedSessions: 20,
    skillFamilies: 3,
    todayExperience: 0,
  );
}

void main() {
  setUp(MomentMemory.reset);

  group('Mind Garden', () {
    testWidgets('a placed fern sprouts from its base and settles', (
      tester,
    ) async {
      final store = MemorySqlStore(NativeDatabase.memory());
      addTearDown(store.close);
      await tester.binding.setSurfaceSize(const Size(700, 1300));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(_app(GardenScreen(store: store)));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Fern · 2 available'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('garden-plot-0')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Place here'));
      await tester.tap(find.text('Place here'));
      await tester.pump();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 120));
      expect(
        tester
            .widgetList<GardenArt>(find.byType(GardenArt))
            .map((a) => a.growth),
        contains(lessThan(1)),
      );
      await tester.pumpAndSettle();
      expect(
        tester
            .widgetList<GardenArt>(find.byType(GardenArt))
            .map((a) => a.growth),
        everyElement(1),
      );
      await tester.pumpWidget(const SizedBox.shrink());
    });
  });

  group('Journey level-up', () {
    final progress = _Progress(400);
    late int level;
    setUp(() async => level = (await progress.loadTrainingProgress()).level);

    testWidgets('the first visit only remembers the level', (tester) async {
      await tester.pumpWidget(
        _app(JourneyScreen(store: progress, openGarden: (_) {})),
      );
      await tester.pumpAndSettle();
      expect(find.byType(Mascot), findsNothing);
      expect(await MomentMemory.read(levelSeenKey), '$level');
    });

    testWidgets('a new level shows Dot with the level sign, once', (
      tester,
    ) async {
      await MomentMemory.write(levelSeenKey, '${level - 1}');
      await tester.pumpWidget(
        _app(JourneyScreen(store: progress, openGarden: (_) {})),
      );
      await tester.pumpAndSettle();
      expect(tester.widget<Mascot>(find.byType(Mascot)).sign, 'Level $level');
      expect(await MomentMemory.read(levelSeenKey), '$level');

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(
        _app(JourneyScreen(store: progress, openGarden: (_) {})),
      );
      await tester.pumpAndSettle();
      expect(find.byType(Mascot), findsNothing);
    });

    testWidgets('reduced motion shows a Level chip instead', (tester) async {
      await MomentMemory.write(levelSeenKey, '${level - 1}');
      await tester.pumpWidget(
        _app(JourneyScreen(store: progress, openGarden: (_) {}), still: true),
      );
      await tester.pumpAndSettle();
      expect(find.byType(Mascot), findsNothing);
      expect(find.widgetWithText(Chip, _copy.journeyLevel(level)), findsOne);
    });
  });

  group('Day complete', () {
    final day = DateTime(2026, 12, 13, 9);
    DailyTrainingPlan plan(int closed) {
      final d = DailyTrainingPlan.calendarDay(day);
      final games = DailyTrainingPlan.scheduledGames(d);
      return DailyTrainingPlan(
        day: d,
        activities: [
          for (var i = 0; i < 3; i++)
            DailyActivity(
              day: d,
              position: i,
              game: games[i],
              seed: 1,
              state: i < closed
                  ? DailyActivityState.completed
                  : DailyActivityState.ready,
              revision: 0,
            ),
        ],
      );
    }

    testWidgets('the last game stacks the cards and Dot cheers once a day', (
      tester,
    ) async {
      var today = plan(2);
      await tester.pumpWidget(
        _app(
          Scaffold(
            body: SingleChildScrollView(
              child: TodayCard(
                loadToday: (_) async => today,
                recent: () async => const [],
                openDaily: () {},
                openChallenge: null,
                openQuick: null,
                openSkill: (_) {},
                now: () => day,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.widget<Mascot>(find.byType(Mascot)).mood, MascotMood.hello);

      today = plan(3);
      homeRefreshTick.value++;
      await tester.pumpAndSettle();
      expect(tester.widget<Mascot>(find.byType(Mascot)).mood, MascotMood.cheer);
      expect(
        await MomentMemory.read(dayCompleteKey),
        '${DailyTrainingPlan.calendarDay(day)}',
      );
      await tester.pumpWidget(const SizedBox.shrink());
    });
  });
}
