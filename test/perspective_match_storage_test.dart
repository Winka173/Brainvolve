import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/spatial/perspective_match_rules.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'v18 recovers model rotation and active inspection without changing the projection grade',
    () async {
      final source = MemorySqlStore(NativeDatabase.memory());
      final target = MemorySqlStore(NativeDatabase.memory());
      addTearDown(source.close);
      addTearDown(target.close);
      var session = await source.startPerspectiveMatch(
        seed: 61,
        tier: PerspectiveMatchTier.advanced,
      );
      for (final action in [
        PerspectiveMatchRun.rotateAction,
        PerspectiveMatchRun.rotateAction,
        PerspectiveMatchRun.inspectAction,
      ]) {
        session = await source.savePerspectiveMatch(
          session,
          action,
          activeMs: session.activeMs + 130,
        );
      }
      final backup = ProgressBackup.decode(
        (await source.exportProgress()).encode(),
      );
      await target.restoreProgress(backup, RestoreMode.merge);
      session = (await target.activePerspectiveMatch())!;
      expect(backup.version, 18);
      expect(backup.perspectiveMatchSessions!.single.toRow(), session.toRow());
      expect(session.replay().turn, 2);
      expect(session.replay().heights, isTrue);

      Future<void> send(String action) async {
        session = await target.savePerspectiveMatch(
          session,
          action,
          activeMs: session.activeMs + 100,
        );
      }

      for (
        var round = 0;
        round < PerspectiveMatchTier.advanced.rounds;
        round++
      ) {
        if (round > 0) await send('-');
        await send('${session.replay().puzzle.answerIndex}');
      }
      expect(session.replay().complete, isTrue);
      final history = (await target.completedHistory(
        game: GameDefinition.perspectiveMatch,
      )).entries.single;
      expect(history.score, 100);
      expect(history.activeMs, session.activeMs);
    },
  );
}
