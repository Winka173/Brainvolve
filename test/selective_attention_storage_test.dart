import 'package:cognivia/core/storage/game_history.dart';
import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/attention/selective_attention_rules.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'v18 retains the cue, deadlines and independently scored timing group',
    () async {
      final source = MemorySqlStore(NativeDatabase.memory());
      final target = MemorySqlStore(NativeDatabase.memory());
      addTearDown(source.close);
      addTearDown(target.close);
      var session = await source.startSelectiveAttention(
        seed: 61,
        tier: SelectiveAttentionTier.advanced,
        mode: SelectiveAttentionMode.timed,
      );
      const show = SelectiveAttentionRun.showAction;
      const respond = SelectiveAttentionRun.respondAction;
      const pass = SelectiveAttentionRun.passAction;
      const advance = SelectiveAttentionRun.advanceAction;
      while (!session.replay().valid) {
        session = await source.saveSelectiveAttention(
          session,
          show,
          activeMs: session.activeMs,
        );
        session = await source.saveSelectiveAttention(
          session,
          pass,
          activeMs: session.activeMs + session.replay().remainingMs,
        );
        session = await source.saveSelectiveAttention(
          session,
          advance,
          activeMs: session.activeMs,
        );
      }
      session = await source.saveSelectiveAttention(
        session,
        show,
        activeMs: session.activeMs + 100,
      );
      final cue = session.replay().stimulus;
      session = await source.saveSelectiveAttentionTime(
        session,
        session.activeMs + 900,
      );
      final archive = ProgressBackup.decode(
        (await source.exportProgress()).encode(),
      );
      await target.restoreProgress(archive, RestoreMode.merge);
      session = (await target.activeSelectiveAttention())!;
      expect(archive.version, 18);
      expect(
        archive.selectiveAttentionSessions!.single.toRow(),
        session.toRow(),
      );
      expect(session.replay().stimulus, cue);
      expect(session.replay().remainingMs, cue.durationMs - 900);
      session = await target.saveSelectiveAttention(
        session,
        respond,
        activeMs: session.activeMs + session.replay().remainingMs,
      );
      expect(session.replay().correct, isFalse);
      expect(session.replay().pressed, isFalse);
      var falseAlarmRecorded = false;
      while (session.completedMs == null) {
        final round = session.replay();
        if (round.reviewing) {
          session = await target.saveSelectiveAttention(
            session,
            advance,
            activeMs: session.activeMs,
          );
        } else if (!round.showing) {
          session = await target.saveSelectiveAttention(
            session,
            show,
            activeMs: session.activeMs + 50,
          );
        } else {
          final press = round.valid || !falseAlarmRecorded;
          if (press && !round.valid) falseAlarmRecorded = true;
          session = await target.saveSelectiveAttention(
            session,
            press ? respond : pass,
            activeMs: session.activeMs + (press ? 200 : round.remainingMs),
          );
        }
      }
      final run = session.replay();
      expect(falseAlarmRecorded, isTrue);
      expect((run.hits, run.withheld, run.falseAlarms), (7, 11, 1));
      final history = (await target.completedHistory(
        game: GameDefinition.selectiveAttention,
      )).entries.single;
      expect(history.timing, HistoryTiming.timed);
      expect(history.score, 90);
      expect(history.activeMs, session.activeMs);
    },
  );
}
