import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/attention/river_watch_rules.dart';
import 'package:cognivia/games/attention/river_watch_screen.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/math/quick_choice.dart';
import 'package:cognivia/games/memory/no_repeat_rules.dart';
import 'package:cognivia/games/memory/pinball_recall_rules.dart';
import 'package:cognivia/games/memory/pinball_recall_screen.dart';
import 'package:cognivia/games/speed/spatial_match_rules.dart';
import 'package:cognivia/games/speed/spatial_match_screen.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/quick_choice_checks.dart';

/// Independent ball tracer using mirror rules written as a lookup table.
int _trace(int n, int entry, Map<int, int> bumpers) {
  const turn = {
    // (bumper, direction) -> direction; directions 0 up, 1 right, 2 down,
    // 3 left. '/' = 0, '\' = 1.
    (0, 0): 1, (0, 1): 0, (0, 2): 3, (0, 3): 2,
    (1, 0): 3, (1, 1): 2, (1, 2): 1, (1, 3): 0,
  };
  const step = [(-1, 0), (0, 1), (1, 0), (0, -1)];
  final e = entry ~/ 10, i = entry % 10;
  var r = e == 0
      ? 0
      : e == 2
      ? n - 1
      : (e == 1 || e == 3 ? i : 0);
  var c = e == 1
      ? n - 1
      : e == 3
      ? 0
      : i;
  var d = const [2, 3, 0, 1][e];
  while (true) {
    final b = bumpers[r * n + c];
    if (b != null) d = turn[(b, d)]!;
    final (dr, dc) = step[d];
    final nr = r + dr, nc = c + dc;
    if (nr < 0) return c;
    if (nc >= n) return 10 + r;
    if (nr >= n) return 20 + c;
    if (nc < 0) return 30 + r;
    r = nr;
    c = nc;
  }
}

void main() {
  test('pinball exits match an independent tracer', () {
    for (final tier in PinballRecallTier.values) {
      for (var seed = 1; seed <= 1000; seed++) {
        for (final q in PinballRecallDeck(seed: seed, tier: tier).questions) {
          final n = q.data[0];
          final bumpers = {for (final b in q.data.skip(3)) b ~/ 2: b % 2};
          expect(bumpers, hasLength(tier.bumpers));
          final exit = _trace(n, q.data[2], bumpers);
          expect(int.parse(q.options[q.answerIndex]), exit);
          expect(q.options.toSet(), hasLength(4));
          expect(
            rollBall(n, q.data[2], bumpers).bounces,
            greaterThanOrEqualTo(tier.minimumBounces),
          );
        }
      }
    }
  });

  test('river answers say whether the thing appeared earlier', () {
    for (final tier in RiverWatchTier.values) {
      for (var seed = 1; seed <= 1000; seed++) {
        final seen = <int>{};
        for (final q in RiverWatchDeck(seed: seed, tier: tier).questions) {
          final kind = q.data.single;
          expect(kind, lessThan(tier.kinds));
          expect(
            q.answerIndex == RiverWatchDeck.seenOption,
            seen.contains(kind),
          );
          seen.add(kind);
        }
      }
    }
  });

  test('spatial match answers compare the two cells', () {
    for (final tier in SpatialMatchTier.values) {
      for (var seed = 1; seed <= 1000; seed++) {
        for (final q in SpatialMatchDeck(seed: seed, tier: tier).questions) {
          expect(
            q.data[2] == q.data[4],
            q.answerIndex == SpatialMatchDeck.same,
          );
          expect(q.data[2], lessThan(tier.side * tier.side));
        }
      }
    }
  });

  test('no repeat: shuffles are permutations; repeats are marked wrong', () {
    for (final tier in NoRepeatTier.values) {
      for (var seed = 1; seed <= 1000; seed++) {
        final deck = NoRepeatDeck(seed: seed, tier: tier);
        expect(deck.layouts, hasLength(tier.items));
        for (final l in deck.layouts) {
          expect([...l]..sort(), List.generate(tier.items, (i) => i));
        }
      }
    }
    final run = NoRepeatRun(NoRepeatDeck(seed: 3, tier: NoRepeatTier.starter));
    final first = run.layout[0];
    run.apply('0');
    expect(run.correct, isTrue);
    run.apply('-');
    run.apply('${run.layout.indexOf(first)}');
    expect(run.correct, isFalse);
    var right = 1;
    while (!run.complete) {
      run.apply('-');
      final fresh = [
        for (var s = 0; s < run.layout.length; s++)
          if (!run.opened.contains(run.layout[s])) s,
      ];
      run.apply('${fresh.first}');
      if (run.correct) right++;
    }
    expect(run.points, (100 * right / 4).round());
  });

  test('snapshots restore and history scores', () async {
    await checkQuickStorage(
      start: (s) =>
          s.startPinballRecall(seed: 9, tier: PinballRecallTier.starter),
      save: (s, x, a, ms) => s.savePinballRecall(x, a, activeMs: ms),
      active: (s) => s.activePinballRecall(),
      replay: (x) => x.replay(),
      row: (x) => x.toRow(),
      completed: (x) => x.completedMs,
      game: GameDefinition.pinballRecall,
    );
    await checkQuickStorage(
      start: (s) => s.startRiverWatch(seed: 9, tier: RiverWatchTier.starter),
      save: (s, x, a, ms) => s.saveRiverWatch(x, a, activeMs: ms),
      active: (s) => s.activeRiverWatch(),
      replay: (x) => x.replay(),
      row: (x) => x.toRow(),
      completed: (x) => x.completedMs,
      game: GameDefinition.riverWatch,
    );
    await checkQuickStorage(
      start: (s) =>
          s.startSpatialMatch(seed: 9, tier: SpatialMatchTier.starter),
      save: (s, x, a, ms) => s.saveSpatialMatch(x, a, activeMs: ms),
      active: (s) => s.activeSpatialMatch(),
      replay: (x) => x.replay(),
      row: (x) => x.toRow(),
      completed: (x) => x.completedMs,
      game: GameDefinition.spatialMatch,
    );
    // No Repeat has its own run: open a fresh treasure every turn.
    final source = MemorySqlStore(NativeDatabase.memory());
    final target = MemorySqlStore(NativeDatabase.memory());
    addTearDown(source.close);
    addTearDown(target.close);
    var s = await source.startNoRepeat(seed: 5, tier: NoRepeatTier.starter);
    s = await source.saveNoRepeat(s, '1', activeMs: 10);
    final backup = ProgressBackup.decode(
      (await source.exportProgress()).encode(),
    );
    expect(backup.coversAllGames, isTrue);
    await target.restoreProgress(backup, RestoreMode.merge);
    final restored = (await target.activeNoRepeat())!;
    expect(restored.toRow(), s.toRow());
    s = restored;
    while (s.completedMs == null) {
      final run = s.replay();
      final action = run.reviewing
          ? '-'
          : '${[for (var k = 0; k < run.layout.length; k++)
              if (!run.opened.contains(run.layout[k])) k].first}';
      s = await target.saveNoRepeat(s, action, activeMs: s.activeMs + 3);
    }
    expect(
      (await target.completedHistory(
        game: GameDefinition.noRepeat,
      )).entries.single.score,
      100,
    );
  });

  testWidgets('Pinball Recall practice in Vietnamese at 200%', (tester) async {
    final store = MemorySqlStore(NativeDatabase.memory());
    addTearDown(store.close);
    final run = QuickChoiceRun(PinballRecallDeck.practice().questions);
    await checkQuickPractice(
      tester,
      PinballRecallScreen(initialSeed: 61, store: store),
      run,
      (copy, i) {
        final p = int.parse(run.puzzle.options[i]);
        final side = [
          copy.pinballRecallTop,
          copy.pinballRecallRight,
          copy.pinballRecallBottom,
          copy.pinballRecallLeft,
        ][p ~/ 10];
        return '${String.fromCharCode(65 + i)}. ${copy.pinballRecallPoint(side, p % 10 + 1)}';
      },
    );
  });

  testWidgets('River Watch practice in Vietnamese at 200%', (tester) async {
    final store = MemorySqlStore(NativeDatabase.memory());
    addTearDown(store.close);
    final run = QuickChoiceRun(RiverWatchDeck.practice().questions);
    await checkQuickPractice(
      tester,
      RiverWatchScreen(initialSeed: 61, store: store),
      run,
      (copy, i) => i == 0 ? copy.riverWatchNew : copy.riverWatchSeen,
    );
  });

  testWidgets('Spatial Match practice in Vietnamese at 200%', (tester) async {
    final store = MemorySqlStore(NativeDatabase.memory());
    addTearDown(store.close);
    final run = QuickChoiceRun(SpatialMatchDeck.practice().questions);
    await checkQuickPractice(
      tester,
      SpatialMatchScreen(initialSeed: 61, store: store),
      run,
      (copy, i) => i == 0 ? copy.spatialMatchSame : copy.spatialMatchDifferent,
    );
  });
}
