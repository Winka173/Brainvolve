import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/spatial/shadow_match_rules.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'v18 recovers the height diagram and preserves ray and grade for each puzzle',
    () async {
      final source = MemorySqlStore(NativeDatabase.memory());
      final target = MemorySqlStore(NativeDatabase.memory());
      addTearDown(source.close);
      addTearDown(target.close);
      var session = await source.startShadowMatch(
        seed: 29,
        tier: ShadowMatchTier.advanced,
      );
      session = await source.saveShadowMatch(
        session,
        ShadowMatchRun.inspectAction,
        activeMs: 220,
      );
      final before = session.replay().puzzle.correct.signature;
      final archive = ProgressBackup.decode(
        (await source.exportProgress()).encode(),
      );
      await target.restoreProgress(archive, RestoreMode.merge);
      session = (await target.activeShadowMatch())!;
      expect(archive.version, 18);
      expect(archive.shadowMatchSessions!.single.toRow(), session.toRow());
      expect(session.replay().inspecting, isTrue);
      expect(session.replay().puzzle.correct.signature, before);

      Future<void> send(String action) async {
        session = await target.saveShadowMatch(
          session,
          action,
          activeMs: session.activeMs + 110,
        );
      }

      for (var i = 0; i < ShadowMatchTier.advanced.rounds; i++) {
        if (i > 0) {
          await send('-');
          expect(session.replay().inspecting, isFalse);
        }
        await send(session.replay().puzzle.answerIndex.toString());
      }
      final history = (await target.completedHistory(
        game: GameDefinition.shadowMatch,
      )).entries.single;
      expect(history.score, 100);
      expect(history.activeMs, session.activeMs);
    },
  );
}
