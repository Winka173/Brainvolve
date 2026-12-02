import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/memory/flash_memory_rules.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'v18 retains a concealed prompt and the independently graded answer',
    () async {
      final source = MemorySqlStore(NativeDatabase.memory());
      final target = MemorySqlStore(NativeDatabase.memory());
      addTearDown(source.close);
      addTearDown(target.close);
      final start = await source.startFlashMemory(
        seed: 71,
        tier: FlashMemoryTier.standard,
      );
      final hidden = await source.saveFlashMemory(
        start,
        FlashMemoryRun.hideAction,
        activeMs: 4800,
      );
      final archive = ProgressBackup.decode(
        (await source.exportProgress()).encode(),
      );
      expect(archive.version, 18);
      await target.restoreProgress(archive, RestoreMode.merge);
      var session = (await target.activeFlashMemory())!;
      expect(session.toRow(), hidden.toRow());
      expect(session.replay().showing, isFalse);
      expect(
        session.replay().puzzle.attribute,
        hidden.replay().puzzle.attribute,
      );
      while (session.completedMs == null) {
        final run = session.replay();
        final action = run.showing
            ? FlashMemoryRun.hideAction
            : run.reviewing
            ? FlashMemoryRun.advanceAction
            : run.puzzle.answerIndex.toString();
        session = await target.saveFlashMemory(
          session,
          action,
          activeMs: session.activeMs + 11,
        );
      }
      expect(await target.activeFlashMemory(), isNull);
      expect((await target.latestFlashMemory())!.toRow(), session.toRow());
      final entries = (await target.completedHistory(
        game: GameDefinition.flashMemory,
      )).entries;
      expect(entries.single.score, 100);
    },
  );
}
