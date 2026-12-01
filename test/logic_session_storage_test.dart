import 'dart:io';

import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/logic/logic_grid_rules.dart';
import 'package:cognivia/games/logic/logic_session.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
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
