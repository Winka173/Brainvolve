import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/math/equation_builder_rules.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'v18 restores exact token identities, slot progress and every evaluated result',
    () async {
      final source = MemorySqlStore(NativeDatabase.memory());
      final target = MemorySqlStore(NativeDatabase.memory());
      addTearDown(source.close);
      addTearDown(target.close);
      var session = await source.startEquationBuilder(
        seed: 61,
        tier: EquationBuilderTier.advanced,
      );
      final first = session.replay().puzzle;
      String tile(int index) => EquationBuilderRun.tileAction(index);
      session = await source.saveEquationBuilder(
        session,
        tile(first.example.first),
        activeMs: 310,
      );
      final backup = ProgressBackup.decode(
        (await source.exportProgress()).encode(),
      );
      await target.restoreProgress(backup, RestoreMode.merge);
      session = (await target.activeEquationBuilder())!;
      expect(backup.version, 18);
      expect(backup.equationBuilderSessions!.single.toRow(), session.toRow());
      expect(session.replay().slots.first, first.example.first);
      expect(session.replay().active, 1);
      while (session.completedMs == null) {
        final run = session.replay();
        final action = run.reviewing
            ? EquationBuilderRun.advanceAction
            : run.slots.contains(null)
            ? tile(run.puzzle.example[run.active])
            : EquationBuilderRun.checkAction;
        session = await target.saveEquationBuilder(
          session,
          action,
          activeMs: session.activeMs + 120,
        );
        if (session.replay().reviewing) {
          expect(session.replay().leftValue, session.replay().rightValue);
        }
      }
      expect(session.replay().hits, 6);
      final history = (await target.completedHistory(
        game: GameDefinition.equationBuilder,
      )).entries.single;
      expect(history.score, 100);
      expect(history.activeMs, session.activeMs);
    },
  );
}
