import 'dart:io';

import 'package:cognivia/core/storage/game_history.dart';
import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/logic/logic_grid_rules.dart';
import 'package:cognivia/games/logic/logic_session.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'measured Logic Grid assignments and pause transfer without changing score',
    () async {
      final source = MemorySqlStore(NativeDatabase.memory());
      final restored = MemorySqlStore(NativeDatabase.memory());
      addTearDown(source.close);
      addTearDown(restored.close);
      final initial = await source.startLogic(
        seed: 72,
        tier: LogicTier.starter,
        measureActiveTime: true,
      );
      final board = LogicPuzzle.generate(
        seed: initial.seed,
        tier: initial.tier,
      );
      final draft = await source.saveLogic(
        initial,
        houses: [board.solution.houses.first, null, null],
        pets: [null, null, null],
        checked: false,
        activeMs: 1500,
      );
      await expectLater(
        source.saveLogic(
          initial,
          houses: draft.houses,
          pets: draft.pets,
          checked: false,
          activeMs: 1700,
        ),
        throwsA(isA<LogicSessionConflict>()),
      );
      await source.saveLogicActiveTime(draft, 4100);
      expect((await source.saveLogicActiveTime(draft, 4100)).activeMs, 4100);
      final file = ProgressBackup.decode(
        (await source.exportProgress()).encode(),
      );
      expect(file.version, ProgressBackup.latestVersion);
      await restored.restoreProgress(file, RestoreMode.merge);
      final resumed = (await restored.activeLogic())!;
      expect(resumed.revision, 1);
      expect(resumed.houses, draft.houses);
      expect(resumed.activeMs, 4100);
      final complete = await restored.saveLogic(
        resumed,
        houses: board.solution.houses,
        pets: board.solution.pets,
        checked: true,
        activeMs: 7250,
      );
      expect(complete.score!.points, 100);
      await expectLater(
        restored.saveLogicActiveTime(resumed, 5000),
        throwsA(isA<LogicSessionConflict>()),
      );
      final day = (await restored.historyActivity(
        HistoryWindow.week,
        asOf: DateTime.now(),
      )).first;
      expect(
        (day.completions, day.measuredSessions, day.activeMs),
        (1, 1, 7250),
      );
      expect((await restored.historyForExport()).single.activeMs, 7250);
    },
  );

  test(
    'draft, partial grade and final grade survive reopening while stale writes fail',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'cognivia-logic-',
      );
      final file = File(
        '${directory.path}${Platform.pathSeparator}play.sqlite',
      );
      var store = MemorySqlStore(NativeDatabase(file));
      addTearDown(() async {
        await store.close();
        if (await file.exists()) await file.delete();
        await directory.delete();
      });
      final initial = await store.startLogic(
        seed: 23,
        tier: LogicTier.standard,
      );
      final draft = await store.saveLogic(
        initial,
        houses: [0, null, 2, null],
        pets: [null, 1, null, null],
        checked: false,
      );
      await store.close();
      store = MemorySqlStore(NativeDatabase(file));
      final reopened = (await store.activeLogic())!;
      expect(reopened.id, draft.id);
      expect(reopened.houses, draft.houses);
      expect(reopened.pets, draft.pets);
      await expectLater(
        store.saveLogic(
          initial,
          houses: [null, 0, null, null],
          pets: [null, null, 2, null],
          checked: false,
        ),
        throwsA(isA<LogicSessionConflict>()),
      );
      final correct = LogicPuzzle.generate(
        seed: reopened.seed,
        tier: reopened.tier,
      ).solution;
      final wrong = correct.pets.map((id) => (id + 1) % 4).toList();
      final partial = await store.saveLogic(
        reopened,
        houses: correct.houses,
        pets: wrong,
        checked: true,
      );
      expect(partial.score!.points, 50);
      expect((await store.activeLogic())!.score!.points, 50);
      final complete = await store.saveLogic(
        partial,
        houses: correct.houses,
        pets: correct.pets,
        checked: true,
      );
      expect(complete.score!.points, 100);
      expect(await store.activeLogic(), isNull);

      await store.close();
      store = MemorySqlStore(NativeDatabase(file));
      expect((await store.latestLogicResult())!.id, complete.id);
      expect((await store.latestLogicResult())!.score!.points, 100);
    },
  );

  test(
    'version 2 backup carries Logic drafts and old backups leave Logic untouched',
    () async {
      final source = MemorySqlStore(NativeDatabase.memory());
      final destination = MemorySqlStore(NativeDatabase.memory());
      addTearDown(source.close);
      addTearDown(destination.close);
      final first = await source.startLogic(seed: 87, tier: LogicTier.starter);
      final draft = await source.saveLogic(
        first,
        houses: [0, null, null],
        pets: [2, null, null],
        checked: false,
      );
      final exported = ProgressBackup.decode(
        (await source.exportProgress()).encode(),
      );
      expect(exported.logicSessions!.single.houses, [0, null, null]);
      expect(
        (await destination.restoreProgress(exported, RestoreMode.merge)).added,
        1,
      );
      expect(
        (await destination.restoreProgress(exported, RestoreMode.merge)).added,
        0,
      );

      final old = ProgressBackup.decode(ProgressBackup([]).encode());
      expect(old.logicSessions, isNull);
      await destination.restoreProgress(old, RestoreMode.replace);
      expect((await destination.activeLogic())!.id, draft.id);

      final opened = (await destination.activeLogic())!;
      await destination.saveLogic(
        opened,
        houses: [null, 1, null],
        pets: [null, 2, null],
        checked: false,
      );
      await expectLater(
        destination.restoreProgress(exported, RestoreMode.merge),
        throwsA(isA<BackupConflict>()),
      );
      expect((await destination.activeLogic())!.houses, [null, 1, null]);
      await destination.restoreProgress(exported, RestoreMode.replace);
      expect((await destination.activeLogic())!.houses, [0, null, null]);
    },
  );

  test('Logic model rejects duplicate or out-of-range assignments', () {
    expect(
      () => LogicSession(
        id: '0' * 32,
        revision: 1,
        seed: 1,
        tier: LogicTier.starter,
        houses: [0, 0, null],
        pets: [null, null, null],
        checked: false,
      ),
      throwsFormatException,
    );
    expect(
      () => LogicSession(
        id: '0' * 32,
        revision: 1,
        seed: 1,
        tier: LogicTier.starter,
        houses: [0, null, 3],
        pets: [null, null, null],
        checked: false,
      ),
      throwsFormatException,
    );
  });
}
