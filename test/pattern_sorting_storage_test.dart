import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/patterns/pattern_sorting_rules.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('v18 restores partial groups and grades the partition', () async {
    final source = MemorySqlStore(NativeDatabase.memory());
    final target = MemorySqlStore(NativeDatabase.memory());
    addTearDown(source.close);
    addTearDown(target.close);
    var session = await source.startPatternSorting(
      seed: 61,
      tier: PatternSortingTier.standard,
    );
    var elapsed = 0;
    Future<void> send(MemorySqlStore store, String action) async {
      elapsed += 50;
      session = await store.savePatternSorting(
        session,
        action,
        activeMs: elapsed,
      );
    }

    for (final card in [0, 0, 4]) {
      await send(source, PatternSortingRun.moveAction(card));
    }
    final archive = ProgressBackup.decode(
      (await source.exportProgress()).encode(),
    );
    await target.restoreProgress(archive, RestoreMode.merge);
    session = (await target.activePatternSorting())!;
    expect(archive.version, 18);
    expect(archive.patternSortingSessions!.single.toRow(), session.toRow());
    expect(session.replay().labels[0], 2);
    expect(session.replay().labels[4], 1);

    Future<void> solve() async {
      if (session.replay().labels.any((label) => label > 0)) {
        await send(target, PatternSortingRun.clearAction);
      }
      final puzzle = session.replay().puzzle;
      final order = <int>[];
      for (final card in puzzle.cards) {
        final v = feature(card, puzzle.attribute);
        if (!order.contains(v)) order.add(v);
      }
      for (final (i, card) in puzzle.cards.indexed) {
        for (
          var t = 0;
          t <= order.indexOf(feature(card, puzzle.attribute));
          t++
        ) {
          await send(target, PatternSortingRun.moveAction(i));
        }
      }
      await send(target, PatternSortingRun.checkAction);
    }

    await solve();
    expect(session.replay().correct, isTrue);
    for (var round = 1; round < PatternSortingTier.standard.rounds; round++) {
      await send(target, PatternSortingRun.advanceAction);
      await solve();
    }
    expect(session.replay().complete, isTrue);
    final history = (await target.completedHistory(
      game: GameDefinition.patternSorting,
    )).entries.single;
    expect(history.score, 100);
    expect(history.activeMs, session.activeMs);
  });
}
