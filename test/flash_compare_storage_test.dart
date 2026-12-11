import 'package:cognivia/core/storage/game_history.dart';
import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/speed/flash_compare_rules.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'v18 restores timed comparisons and counts late answers as misses',
    () async {
      final source = MemorySqlStore(NativeDatabase.memory());
      final target = MemorySqlStore(NativeDatabase.memory());
      addTearDown(source.close);
      addTearDown(target.close);
      var session = await source.startFlashCompare(
        seed: 61,
        tier: FlashCompareTier.advanced,
        mode: TimedChoiceMode.timed,
      );
      var clock = 0;
      Future<void> send(MemorySqlStore store, String action, int gap) async {
        clock += gap;
        session = await store.saveFlashCompare(
          session,
          action,
          activeMs: clock,
        );
      }

      String right() =>
          FlashCompareRun.answerAction(session.replay().problem.answerIndex);

      await send(source, FlashCompareRun.showAction, 25);
      await send(source, right(), 640);
      await send(source, right(), FlashCompareTier.advanced.windowMs + 1);
      final archive = ProgressBackup.decode(
        (await source.exportProgress()).encode(),
      );
      await target.restoreProgress(archive, RestoreMode.merge);
      session = (await target.activeFlashCompare())!;
      expect(archive.version, 18);
      expect(archive.flashCompareSessions!.single.toRow(), session.toRow());
      expect(session.replay().timeouts, 1);
      expect(session.replay().responses.first.responseMs, 640);
      while (!session.replay().complete) {
        final run = session.replay();
        if (run.reviewing) {
          await send(target, FlashCompareRun.advanceAction, 20);
        } else if (!run.showing) {
          await send(target, FlashCompareRun.showAction, 20);
        } else {
          await send(target, right(), 450);
        }
      }
      final run = session.replay();
      expect(run.correctCount, run.questionCount - 1);
      final history = (await target.completedHistory(
        game: GameDefinition.flashCompare,
      )).entries.single;
      expect(history.score, run.points);
      expect(history.timing, HistoryTiming.timed);
    },
  );
}
