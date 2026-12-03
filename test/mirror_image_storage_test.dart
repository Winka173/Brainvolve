import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/spatial/mirror_image_rules.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'v18 restores the exact axis, candidate and grade without counting it twice',
    () async {
      final source = MemorySqlStore(NativeDatabase.memory());
      final target = MemorySqlStore(NativeDatabase.memory());
      addTearDown(source.close);
      addTearDown(target.close);
      var session = await source.startMirrorImage(
        seed: 61,
        tier: MirrorImageTier.advanced,
      );
      final first = session.replay().puzzle;
      final wrong = (first.answerIndex + 1) % first.optionCount;
      session = await source.saveMirrorImage(session, '$wrong', activeMs: 113);
      final backup = ProgressBackup.decode(
        (await source.exportProgress()).encode(),
      );
      await target.restoreProgress(backup, RestoreMode.merge);
      session = (await target.activeMirrorImage())!;
      expect(backup.version, 18);
      expect(backup.mirrorImageSessions!.single.toRow(), session.toRow());
      expect(session.replay().puzzle.axis, first.axis);
      expect(session.replay().selected, wrong);
      expect(session.replay().correct, isFalse);

      Future<void> send(String action) async {
        session = await target.saveMirrorImage(
          session,
          action,
          activeMs: session.activeMs + 100,
        );
      }

      for (var round = 1; round < MirrorImageTier.advanced.rounds; round++) {
        await send('-');
        await send('${session.replay().puzzle.answerIndex}');
      }
      expect(session.replay().complete, isTrue);
      final history = (await target.completedHistory(
        game: GameDefinition.mirrorImage,
      )).entries.single;
      expect(history.score, 90);
      expect(history.activeMs, session.activeMs);
    },
  );
}
