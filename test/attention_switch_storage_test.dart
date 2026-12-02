import 'package:cognivia/core/storage/game_history.dart';
import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/attention/attention_switch_rules.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'v18 preserves the two competing cues, timer and task-specific score',
    () async {
      final source = MemorySqlStore(NativeDatabase.memory());
      final target = MemorySqlStore(NativeDatabase.memory());
      addTearDown(source.close);
      addTearDown(target.close);
      var session = await source.startAttentionSwitch(
        seed: 61,
        tier: AttentionSwitchTier.advanced,
        mode: AttentionSwitchMode.timed,
      );
      const show = AttentionSwitchRun.showAction;
      const next = AttentionSwitchRun.advanceAction;
      session = await source.saveAttentionSwitch(session, show, activeMs: 310);
      final first = session.replay().cue;
      session = await source.saveAttentionSwitchTime(session, 1330);
      final backup = ProgressBackup.decode(
        (await source.exportProgress()).encode(),
      );
      await target.restoreProgress(backup, RestoreMode.merge);
      session = (await target.activeAttentionSwitch())!;
      expect(backup.version, 18);
      expect(backup.attentionSwitchSessions!.single.toRow(), session.toRow());
      final recovered = session.replay();
      expect(
        (
          recovered.cue.task,
          recovered.cue.arrow,
          recovered.cue.leftDots,
          recovered.cue.rightDots,
        ),
        (first.task, first.arrow, first.leftDots, first.rightDots),
      );
      expect(recovered.remainingMs, 2080);
      session = await target.saveAttentionSwitch(
        session,
        first.answer.action,
        activeMs: 3410,
      );
      expect(session.replay().timedOut, isTrue);
      while (session.completedMs == null) {
        final run = session.replay();
        final action = run.reviewing
            ? next
            : run.showing
            ? run.cue.answer.action
            : show;
        session = await target.saveAttentionSwitch(
          session,
          action,
          activeMs: session.activeMs + 180,
        );
      }
      final result = session.replay();
      expect(result.arrowHits, first.task == AttentionTask.arrow ? 7 : 8);
      expect(result.dotHits, first.task == AttentionTask.dots ? 7 : 8);
      expect(result.conflictHits, first.conflicting ? 7 : 8);
      expect(result.timeouts, 1);
      final history = (await target.completedHistory(
        game: GameDefinition.attentionSwitch,
      )).entries.single;
      expect(history.score, 94);
      expect(history.timing, HistoryTiming.timed);
      expect(history.activeMs, session.activeMs);
    },
  );
}
