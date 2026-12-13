import 'package:cognivia/core/storage/game_history.dart';
import 'package:cognivia/features/insights/achievements.dart';
import 'package:cognivia/features/insights/achievements_screen.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

HistoryEntry entry(
  GameDefinition game,
  int day, {
  int score = 80,
  String tier = 'starter',
}) => HistoryEntry(
  game: game,
  id: '$game$day$score',
  completedAt: DateTime(2026, 12, day, 9),
  score: score,
  maximum: 100,
  tier: tier,
  timing: HistoryTiming.selfPaced,
  variant: HistoryVariant.regular,
  scoreVersion: 1,
);

void main() {
  final now = DateTime(2026, 12, 13, 20);

  test('achievements show the next step and count only own history', () {
    final history = [
      for (var d = 1; d <= 12; d++) entry(GameDefinition.logic, d),
      entry(GameDefinition.memory, 13, score: 100, tier: 'advanced'),
    ];
    final list = achievementsFrom(history, now);
    final sessions = list.firstWhere((a) => a.kind == AchievementKind.sessions);
    expect((sessions.progress, sessions.target), (13, 50));
    final perfect = list.firstWhere((a) => a.kind == AchievementKind.perfect);
    expect((perfect.progress, perfect.target, perfect.earned), (1, 10, false));
    final logic = list.firstWhere((a) => a.skill == SkillAxis.logic);
    expect(logic.earned, isTrue);
    final tried = list.firstWhere((a) => a.kind == AchievementKind.skillsTried);
    expect(tried.progress, 2);
    final streak = list.firstWhere((a) => a.kind == AchievementKind.streak);
    expect(streak.progress, 13);
  });

  test('the skill profile averages the latest sessions per skill', () {
    final profile = skillProfile([
      entry(GameDefinition.logic, 1, score: 40),
      entry(GameDefinition.logic, 2, score: 80),
      entry(GameDefinition.memory, 3, score: 100),
    ], perSkill: 1);
    expect(profile[SkillAxis.logic], .8);
    expect(profile[SkillAxis.memory], 1.0);
    expect(profile.containsKey(SkillAxis.math), isFalse);
  });

  testWidgets('the screen lays out at 320 px and 200% text', (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('vi'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: AchievementsScreen(
          history: () async => [entry(GameDefinition.logic, 13)],
          now: () => now,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Thành tựu'), findsWidgets);
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -5000));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
