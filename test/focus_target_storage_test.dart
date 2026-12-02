import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/attention/focus_target_rules.dart';
import 'package:cognivia/games/attention/focus_target_session.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'retains exact mid-board selection, time and final history across transfer',
    () async {
      final source = MemorySqlStore(NativeDatabase.memory());
      final target = MemorySqlStore(NativeDatabase.memory());
      addTearDown(source.close);
      addTearDown(target.close);

      final started = await source.startFocusTarget(
        seed: 27,
        tier: FocusTargetTier.starter,
      );
      final chosen = started.replay().puzzle.targets.first;
      final action = chosen.toRadixString(20);
      final saved = await source.saveFocusTarget(
        started,
        action,
        activeMs: 110,
      );
      expect(
        (await source.saveFocusTarget(started, action, activeMs: 110)).toRow(),
        saved.toRow(),
      );
      await expectLater(
        source.saveFocusTarget(started, action, activeMs: 200),
        throwsA(isA<FocusTargetConflict>()),
      );

      final archive = ProgressBackup.decode(
        (await source.exportProgress()).encode(),
      );
      expect(archive.version, 18);
      expect(archive.coversAllGames, isTrue);
      await target.restoreProgress(archive, RestoreMode.merge);
      await target.restoreProgress(
        ProgressBackup(const [], sudokuSessions: const []),
        RestoreMode.replace,
      );
      var checkpoint = (await target.activeFocusTarget())!;
      expect(checkpoint.toRow(), saved.toRow());
      expect(checkpoint.replay().selection, {chosen});

      while (checkpoint.completedMs == null) {
        final run = checkpoint.replay();
        final nextAction = run.reviewing
            ? FocusTargetRun.advance
            : run.ready
            ? FocusTargetRun.submit
            : run.puzzle.targets
                  .difference(run.selection)
                  .first
                  .toRadixString(20);
        checkpoint = await target.saveFocusTarget(
          checkpoint,
          nextAction,
          activeMs: checkpoint.activeMs + 30,
        );
      }
      expect(await target.activeFocusTarget(), isNull);
      expect((await target.latestFocusTarget())!.toRow(), checkpoint.toRow());
      final result = (await target.completedHistory(
        game: GameDefinition.focusTarget,
      )).entries.single;
      expect(result.score, 100);
      expect(result.activeMs, checkpoint.activeMs);
    },
  );

  test('rejects a premature grade and an action outside the selected tier', () {
    final row = FocusTargetSession(
      id: 'f' * 32,
      seed: 27,
      tier: FocusTargetTier.starter,
      actions: '',
      activeMs: 0,
    ).toRow();
    for (final patch in [
      {'actions': '!', 'revision': 1},
      {'actions': 'j', 'revision': 1},
      {'actions': '-', 'revision': 1},
      {'completedMs': 50},
    ]) {
      expect(
        () => FocusTargetSession.decode({...row, ...patch}),
        throwsFormatException,
      );
    }
  });
}
