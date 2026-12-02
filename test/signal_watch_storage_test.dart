import 'package:cognivia/core/storage/game_history.dart';
import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/attention/signal_watch_rules.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'v18 preserves the latched mark, timer and a late mark as a miss',
    () async {
      final source = MemorySqlStore(NativeDatabase.memory());
      final target = MemorySqlStore(NativeDatabase.memory());
      addTearDown(source.close);
      addTearDown(target.close);
      var session = await source.startSignalWatch(
        seed: 61,
        tier: SignalWatchTier.starter,
        mode: SignalWatchMode.timed,
      );
      const show = SignalWatchRun.showAction;
      const mark = SignalWatchRun.markAction;
      const end = SignalWatchRun.endCueAction;
      const advance = SignalWatchRun.advanceAction;
      session = await source.saveSignalWatch(session, show, activeMs: 100);
      final opening = session.replay().cue;
      expect(opening.mark, isNot(SignalMark.doubleBeacon));
      session = await source.saveSignalWatch(session, mark, activeMs: 200);
      session = await source.saveSignalWatchTime(session, 800);
      final archive = ProgressBackup.decode(
        (await source.exportProgress()).encode(),
      );
      await target.restoreProgress(archive, RestoreMode.merge);
      session = (await target.activeSignalWatch())!;
      expect(archive.version, 18);
      expect(archive.signalWatchSessions!.single.toRow(), session.toRow());
      expect(session.replay().cue, opening);
      expect(session.replay().marked, isTrue);
      expect(session.replay().remainingMs, opening.durationMs - 700);
      session = await target.saveSignalWatch(
        session,
        end,
        activeMs: session.activeMs + session.replay().remainingMs,
      );
      var late = false;
      while (session.completedMs == null) {
        final run = session.replay();
        if (run.reviewing) {
          session = await target.saveSignalWatch(
            session,
            advance,
            activeMs: session.activeMs,
          );
        } else if (!run.showing) {
          session = await target.saveSignalWatch(
            session,
            show,
            activeMs: session.activeMs + 50,
          );
        } else {
          final signal = run.cue.mark == SignalMark.doubleBeacon;
          final lateMark = signal && !late;
          if (lateMark) late = true;
          if (signal && !lateMark && !run.marked) {
            session = await target.saveSignalWatch(
              session,
              mark,
              activeMs: session.activeMs + 1,
            );
          } else {
            session = await target.saveSignalWatch(
              session,
              lateMark ? mark : end,
              activeMs: session.activeMs + run.remainingMs,
            );
          }
        }
      }
      final run = session.replay();
      expect((run.detections, run.misses, run.falseAlarms), (3, 1, 1));
      final history = (await target.completedHistory(
        game: GameDefinition.signalWatch,
      )).entries.single;
      expect(history.timing, HistoryTiming.timed);
      expect(history.score, 75);
      expect(history.activeMs, session.activeMs);
    },
  );
}
