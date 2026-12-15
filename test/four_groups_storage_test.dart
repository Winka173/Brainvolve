import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/language/four_groups_rules.dart';
import 'package:cognivia/games/language/four_groups_session.dart';
import 'package:cognivia/games/language/word_builder_rules.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('snapshots restore a Vietnamese selection and score history', () async {
    final source = MemorySqlStore(NativeDatabase.memory());
    final target = MemorySqlStore(NativeDatabase.memory());
    addTearDown(source.close);
    addTearDown(target.close);
    var active = await source.startFourGroups(
      seed: 23,
      tier: FourGroupsTier.starter,
      language: WordLanguage.vietnamese,
    );
    active = await source.saveFourGroups(
      active,
      FourGroupsRun.tileAction(2),
      activeMs: 30,
    );
    final checkpoint = active;
    final backup = ProgressBackup.decode(
      (await source.exportProgress()).encode(),
    );
    expect(backup.version, 18);
    expect(backup.coversAllGames, isTrue);
    await target.restoreProgress(backup, RestoreMode.merge);
    active = (await target.activeFourGroups())!;
    expect(active.toRow(), checkpoint.toRow());
    expect(active.replay().selected, [2]);
    active = await target.saveFourGroups(
      active,
      FourGroupsRun.tileAction(2),
      activeMs: 35,
    );
    while (active.completedMs == null) {
      final run = active.replay();
      if (run.reviewing) {
        active = await target.saveFourGroups(
          active,
          FourGroupsRun.advanceAction,
          activeMs: active.activeMs,
        );
        continue;
      }
      final p = run.puzzle;
      for (final g in p.groups) {
        for (final w in g.words) {
          active = await target.saveFourGroups(
            active,
            FourGroupsRun.tileAction(p.tiles.indexOf(w)),
            activeMs: active.activeMs + 4,
          );
        }
        active = await target.saveFourGroups(
          active,
          FourGroupsRun.submitAction,
          activeMs: active.activeMs + 4,
        );
      }
    }
    final entries = (await target.completedHistory(
      game: GameDefinition.fourGroups,
    )).entries;
    expect(entries.single.score, 100);
  });

  test('checkpoint validation rejects bad tiles and early submits', () {
    final row = FourGroupsSession(
      id: 'd' * 32,
      seed: 43,
      tier: FourGroupsTier.starter,
      language: WordLanguage.english,
      actions: 'A',
      activeMs: 37,
    ).toRow();
    for (final patch in [
      {'actions': 'Z'},
      {'actions': '.'},
      {'actions': 'ABCDE'},
      {'language': 'unknown'},
      {'completedMs': 30},
      {'scoreVersion': 0},
      {'revision': 6},
    ]) {
      expect(
        () => FourGroupsSession.decode({...row, ...patch}),
        throwsFormatException,
        reason: '$patch',
      );
    }
  });
}
