import 'package:cognivia/app/today_card.dart';
import 'package:cognivia/core/storage/game_history.dart';
import 'package:cognivia/features/training/daily_training.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/l10n/game_copy.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final copy = lookupAppLocalizations(const Locale('en'));
  final day = DateTime(2026, 12, 13, 9);

  DailyTrainingPlan plan(List<DailyActivityState> states) {
    final d = DailyTrainingPlan.calendarDay(day);
    final games = DailyTrainingPlan.scheduledGames(d);
    return DailyTrainingPlan(
      day: d,
      activities: [
        for (final (i, state) in states.indexed)
          DailyActivity(
            day: d,
            position: i,
            game: games[i],
            seed: 1,
            state: state,
            revision: 0,
          ),
      ],
    );
  }

  Future<void> pump(
    WidgetTester tester,
    DailyTrainingPlan today, {
    List<HistoryEntry> recent = const [],
    ValueChanged<SkillAxis>? openSkill,
    DateTime Function()? now,
    Future<DailyTrainingPlan> Function(DateTime)? loadToday,
  }) => tester.pumpWidget(
    MaterialApp(
      navigatorObservers: [homeRouteObserver],
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: SingleChildScrollView(
          child: TodayCard(
            key: ObjectKey(today),
            loadToday: loadToday ?? (_) async => today,
            recent: () async => recent,
            openDaily: () {},
            openChallenge: null,
            openQuick: () {},
            openSkill: openSkill ?? (_) {},
            now: now ?? () => day,
          ),
        ),
      ),
    ),
  );

  testWidgets('Today reloads its plan when the app resumes on a new day', (
    tester,
  ) async {
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    var current = day;
    final loaded = <DateTime>[];
    await pump(
      tester,
      plan(const []),
      now: () => current,
      loadToday: (date) async {
        loaded.add(date);
        return DailyTrainingPlan(
          day: DailyTrainingPlan.calendarDay(date),
          activities: const [],
        );
      },
    );
    await tester.pumpAndSettle();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    current = DateTime(day.year, day.month, day.day + 1, 9);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(loaded, [day, current]);
  });

  testWidgets('the button follows the day: start, continue, done', (
    tester,
  ) async {
    const ready = DailyActivityState.ready;
    const done = DailyActivityState.completed;
    await pump(tester, plan([ready, ready, ready]));
    await tester.pumpAndSettle();
    expect(find.text(copy.homeGreetingMorning), findsOneWidget);
    expect(find.widgetWithText(FilledButton, copy.dailyTitle), findsOneWidget);
    expect(find.bySemanticsLabel(copy.homeProgressLabel(0, 3)), findsOneWidget);

    final partial = plan([done, ready, ready]);
    await pump(tester, partial);
    await tester.pumpAndSettle();
    expect(
      find.text(copy.homeContinue(partial.activities[1].game.title(copy))),
      findsOneWidget,
    );

    await pump(tester, plan([done, DailyActivityState.skipped, done]));
    await tester.pumpAndSettle();
    expect(find.text(copy.homeDone), findsOneWidget);
    expect(find.text(copy.homeDoneSummary(3)), findsOneWidget);
    expect(find.text(copy.homeQuick), findsOneWidget);
  });

  testWidgets('home suggests a skill that has not been played', (tester) async {
    SkillAxis? opened;
    final recent = [
      for (final skill in SkillAxis.values.skip(1))
        HistoryEntry(
          game: GameDefinition.values.firstWhere((g) => g.primary == skill),
          id: skill.name,
          completedAt: day.subtract(const Duration(hours: 2)),
          score: 1,
          maximum: 1,
          tier: 'starter',
          timing: HistoryTiming.selfPaced,
          variant: HistoryVariant.regular,
          scoreVersion: 1,
        ),
    ];
    await pump(
      tester,
      plan(const []),
      recent: recent,
      openSkill: (skill) => opened = skill,
    );
    await tester.pumpAndSettle();
    final label = copy.homeSuggest(SkillAxis.memory.label(copy));
    expect(find.text(label), findsOneWidget);
    await tester.tap(find.text(label));
    expect(opened, SkillAxis.memory);
  });
}
