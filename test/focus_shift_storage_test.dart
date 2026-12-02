import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/attention/focus_shift_rules.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'v18 preserves a previous-criterion response and split accuracy',
    () async {
      final source = MemorySqlStore(NativeDatabase.memory());
      addTearDown(source.close);
      var active = await source.startFocusShift(
        seed: 61,
        tier: FocusShiftTier.advanced,
      );
      while (!active.replay().puzzle.switched) {
        final run = active.replay();
        final action = run.reviewing
            ? FocusShiftRun.advanceAction
            : run.puzzle.answerIndex.toRadixString(20);
        active = await source.saveFocusShift(
          active,
          action,
          activeMs: active.activeMs + 10,
        );
      }
      final trial = active.replay().puzzle;
      final lure = trial.cards.indexWhere(
        (card) => FocusShiftTrial.matches(card, trial.old!),
      );
      active = await source.saveFocusShift(
        active,
        lure.toRadixString(20),
        activeMs: active.activeMs + 10,
      );
      final archive = ProgressBackup.decode(
        (await source.exportProgress()).encode(),
      );
      final target = MemorySqlStore(NativeDatabase.memory());
      addTearDown(target.close);
      await target.restoreProgress(archive, RestoreMode.merge);
      var recovered = (await target.activeFocusShift())!;
      expect(archive.version, 18);
      expect(archive.focusShiftSessions!.single.toRow(), active.toRow());
      expect(recovered.replay().puzzle.cards, trial.cards);
      expect(recovered.replay().puzzle.old, trial.old);
      expect(recovered.replay().selected, lure);
      expect(recovered.replay().correct, isFalse);
      while (recovered.completedMs == null) {
        final run = recovered.replay();
        final action = run.reviewing
            ? FocusShiftRun.advanceAction
            : run.puzzle.answerIndex.toRadixString(20);
        recovered = await target.saveFocusShift(
          recovered,
          action,
          activeMs: recovered.activeMs + 10,
        );
      }
      final run = recovered.replay();
      expect((run.switchedCorrect, run.switchedTotal), (9, 10));
      expect((run.steadyCorrect, run.steadyTotal), (4, 4));
      final history = (await target.completedHistory(
        game: GameDefinition.focusShift,
      )).entries.single;
      expect(history.score, 93);
      expect(history.activeMs, recovered.activeMs);
    },
  );
}
