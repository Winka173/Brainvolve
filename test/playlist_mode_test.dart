import 'package:cognivia/core/storage/game_history.dart';
import 'package:cognivia/features/challenge/daily_challenge.dart';
import 'package:cognivia/features/modes/playlist_mode.dart';
import 'package:cognivia/features/modes/playlist_screen.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/l10n/game_copy.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('plans follow their shape for 2,000 seeds', () {
    final skills = {for (final g in PlaylistPlan.pool) g.primary};
    for (var seed = 1; seed <= 2000; seed++) {
      final quick = PlaylistPlan.build(GameMode.quickTraining, seed * 97);
      expect(quick.steps, hasLength(2));
      expect(quick.steps[0].game.primary, isNot(quick.steps[1].game.primary));
      final deep = PlaylistPlan.build(GameMode.deepTraining, seed * 97);
      expect(deep.steps, hasLength(6));
      expect({for (final s in deep.steps) s.game}, hasLength(6));
      for (var i = 1; i < 6; i++) {
        expect(
          deep.steps[i].game.primary,
          isNot(deep.steps[i - 1].game.primary),
        );
      }
      final marathon = PlaylistPlan.build(GameMode.brainMarathon, seed * 97);
      expect(
        [for (final s in marathon.steps) s.game.primary],
        [
          for (final skill in SkillAxis.values)
            if (skills.contains(skill)) skill,
        ],
      );
      for (final plan in [quick, deep, marathon]) {
        for (final step in plan.steps) {
          expect(step.seed, inInclusiveRange(1, 1000000000));
          expect(step.game.access, GameAccess.free);
          expect(step.game, isNot(GameDefinition.memory));
        }
      }
      final again = PlaylistPlan.build(GameMode.deepTraining, seed * 97);
      expect(again.steps, deep.steps);
    }
  });

  testWidgets('Quick Training plays its steps in order', (tester) async {
    await tester.binding.setSurfaceSize(const Size(400, 1200));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final copy = lookupAppLocalizations(const Locale('en'));
    final plan = PlaylistPlan.build(GameMode.quickTraining, 42);
    final store = _Store();
    final opened = <(GameDefinition, int?)>[];
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: PlaylistScreen(
          mode: GameMode.quickTraining,
          store: store,
          seed: 42,
          openGame: (game, {seed}) {
            opened.add((game, seed));
            return const Scaffold(body: Text('game'));
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text(copy.playlistProgress(0, 2)), findsOneWidget);
    for (final (i, step) in plan.steps.indexed) {
      await tester.tap(find.text(copy.playlistPlay(step.game.title(copy))));
      await tester.pumpAndSettle();
      store.done[(step.game, step.seed)] = HistoryEntry(
        game: step.game,
        id: '$i',
        completedAt: DateTime(2026, 12, 11),
        score: 90,
        maximum: 100,
        tier: 'starter',
        timing: HistoryTiming.selfPaced,
        variant: HistoryVariant.regular,
        scoreVersion: 1,
        activeMs: 90000,
      );
      Navigator.of(tester.element(find.text('game'))).pop();
      await tester.pumpAndSettle();
    }
    expect(opened, [for (final s in plan.steps) (s.game, s.seed)]);
    expect(find.text(copy.playlistDone(2, 3)), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

class _Store implements DailyChallengeStore {
  final runs = <GameMode, Map<String, Object?>>{};

  @override
  Future<Map<String, Object?>?> loadModeRun(GameMode mode) async => runs[mode];

  @override
  Future<void> saveModeRun(GameMode mode, Map<String, Object?> state) async =>
      runs[mode] = state;

  @override
  Future<void> clearModeRun(GameMode mode) async => runs.remove(mode);

  @override
  Future<int?> unfinishedSeed(GameDefinition game) async => null;

  @override
  Future<void> discardUnfinished(GameDefinition game) async {}

  final done = <(GameDefinition, int), HistoryEntry>{};

  @override
  Future<HistoryEntry?> bestChallengeResult(
    GameDefinition game,
    int seed,
  ) async => null;

  @override
  Future<List<HistoryEntry>> seededResultsSince(
    GameDefinition game,
    int seed,
    DateTime since,
  ) async => [?done[(game, seed)]];
}
