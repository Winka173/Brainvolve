import 'package:cognivia/core/storage/game_history.dart';
import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/attention/peripheral_focus_rules.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'v18 preserves an active timed layout, marks, and distinct timed history',
    () async {
      final source = MemorySqlStore(NativeDatabase.memory());
      final target = MemorySqlStore(NativeDatabase.memory());
      addTearDown(source.close);
      addTearDown(target.close);
      var current = await source.startPeripheralFocus(
        seed: 61,
        tier: PeripheralFocusTier.advanced,
        mode: PeripheralFocusMode.timed,
      );
      const show = PeripheralFocusRun.showAction;
      const hide = PeripheralFocusRun.hideAction;
      const check = PeripheralFocusRun.checkAction;
      const advance = PeripheralFocusRun.advanceAction;
      current = await source.savePeripheralFocus(current, show, activeMs: 750);
      current = await source.savePeripheralFocusTime(current, 2250);
      final panel = current.replay().panel;
      final backup = ProgressBackup.decode(
        (await source.exportProgress()).encode(),
      );
      await target.restoreProgress(backup, RestoreMode.merge);
      current = (await target.activePeripheralFocus())!;
      expect(backup.version, 18);
      expect(backup.peripheralFocusSessions!.single.toRow(), current.toRow());
      expect(current.replay().panel.cells, panel.cells);
      expect(current.replay().remainingMs, 2000);
      current = await target.savePeripheralFocus(current, hide, activeMs: 4250);
      final wrong = panel.tier.zones.firstWhere(
        (cell) => !panel.signalZones.contains(cell),
      );
      current = await target.savePeripheralFocus(
        current,
        PeripheralFocusRun.mark(wrong),
        activeMs: 4280,
      );
      expect((await target.activePeripheralFocus())!.replay().marked, {wrong});
      current = await target.savePeripheralFocus(
        current,
        check,
        activeMs: 4300,
      );
      expect(
        (
          current.replay().hits,
          current.replay().misses,
          current.replay().falseMarks,
        ),
        (0, 2, 1),
      );
      while (current.completedMs == null) {
        final run = current.replay();
        final action = switch (run.phase) {
          PeripheralPhase.review => advance,
          PeripheralPhase.ready => show,
          PeripheralPhase.visible => hide,
          PeripheralPhase.answer
              when run.marked.length == run.panel.tier.targets =>
            check,
          PeripheralPhase.answer => PeripheralFocusRun.mark(
            run.panel.signalZones.difference(run.marked).first,
          ),
        };
        current = await target.savePeripheralFocus(
          current,
          action,
          activeMs:
              current.activeMs +
              (run.phase == PeripheralPhase.visible ? run.remainingMs : 40),
        );
      }
      final run = current.replay();
      expect((run.wins, run.hits, run.misses, run.falseMarks), (9, 18, 2, 1));
      final history = (await target.completedHistory(
        game: GameDefinition.peripheralFocus,
      )).entries.single;
      expect(history.timing, HistoryTiming.timed);
      expect(history.score, 90);
      expect(history.activeMs, current.activeMs);
    },
  );
}
