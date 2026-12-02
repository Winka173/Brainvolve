import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/attention/visual_filter_rules.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('v18 preserves an exact compound predicate and picked cards', () async {
    final source = MemorySqlStore(NativeDatabase.memory());
    final target = MemorySqlStore(NativeDatabase.memory());
    addTearDown(source.close);
    addTearDown(target.close);
    var session = await source.startVisualFilter(
      seed: 61,
      tier: VisualFilterTier.advanced,
    );
    final panel = session.replay().panel;
    final excluded = panel.rule.excluded;
    final distractor = panel.tiles.indexWhere(
      (tile) => tile.quantity == excluded,
    );
    session = await source.saveVisualFilter(
      session,
      VisualFilterRun.mark(distractor),
      activeMs: 360,
    );
    final archive = ProgressBackup.decode(
      (await source.exportProgress()).encode(),
    );
    await target.restoreProgress(archive, RestoreMode.merge);
    session = (await target.activeVisualFilter())!;
    expect(archive.version, 18);
    expect(archive.visualFilterSessions!.single.toRow(), session.toRow());
    expect(session.replay().panel.tiles, panel.tiles);
    expect(session.replay().panel.rule.excluded, excluded);
    expect(session.replay().picked, {distractor});
    final firstCorrect = panel.matches.first;
    for (final board in session.replay().deck.panels.indexed) {
      for (final card in board.$2.matches.where(
        (index) => board.$1 != 0 || index != firstCorrect,
      )) {
        session = await target.saveVisualFilter(
          session,
          VisualFilterRun.mark(card),
          activeMs: session.activeMs + 82,
        );
      }
      session = await target.saveVisualFilter(
        session,
        VisualFilterRun.checkAction,
        activeMs: session.activeMs + 20,
      );
      if (session.completedMs == null) {
        session = await target.saveVisualFilter(
          session,
          VisualFilterRun.advanceAction,
          activeMs: session.activeMs,
        );
      }
    }
    final run = session.replay();
    expect((run.hits, run.misses, run.falseMarks), (35, 1, 1));
    final entry = (await target.completedHistory(
      game: GameDefinition.visualFilter,
    )).entries.single;
    expect(entry.score, 97);
    expect(entry.activeMs, session.activeMs);
  });
}
