import 'package:cognivia/core/storage/game_history.dart';
import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/speed/color_rush_rules.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'Timed ×1.5 widens every window and is stored apart from timed',
    () async {
      final source = MemorySqlStore(NativeDatabase.memory());
      final target = MemorySqlStore(NativeDatabase.memory());
      addTearDown(source.close);
      addTearDown(target.close);
      var session = await source.startColorRush(
        seed: 61,
        tier: ColorRushTier.starter,
        mode: TimedChoiceMode.extended,
      );
      final window = ColorRushTier.starter.windowMs;
      var clock = 0;
      Future<void> send(MemorySqlStore store, String action, int gap) async {
        clock += gap;
        session = await store.saveColorRush(session, action, activeMs: clock);
      }

      String right() =>
          ColorRushRun.answerAction(session.replay().problem.answerIndex);

      await send(source, ColorRushRun.showAction, 50);
      expect(session.replay().windowMs, window * 3 ~/ 2);
      // Late for normal timed play, still inside the wider window.
      await send(source, right(), window + 10);
      expect(session.replay().timeouts, 0);
      // Past the wider window: recorded as a timeout.
      await send(source, right(), window * 3 ~/ 2 + 10);
      expect(session.replay().timeouts, 1);

      final archive = ProgressBackup.decode(
        (await source.exportProgress()).encode(),
      );
      await target.restoreProgress(archive, RestoreMode.merge);
      session = (await target.activeColorRush())!;
      expect(session.mode, TimedChoiceMode.extended);
      while (!session.replay().complete) {
        final run = session.replay();
        if (run.reviewing) {
          await send(target, ColorRushRun.advanceAction, 20);
        } else if (!run.showing) {
          await send(target, ColorRushRun.showAction, 20);
        } else {
          await send(target, right(), 500);
        }
      }
      final history = (await target.completedHistory(
        game: GameDefinition.colorRush,
      )).entries.single;
      expect(history.timing, HistoryTiming.timed);
      expect(history.variant, HistoryVariant.extendedTime);
    },
  );
}
