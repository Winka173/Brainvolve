import 'dart:io';

import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/problem_solving/water_sort_rules.dart';
import 'package:cognivia/games/problem_solving/water_sort_session.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'water history restarts, restores and preserves effort through undo',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'cognivia-water-',
      );
      final file = File(
        '${directory.path}${Platform.pathSeparator}play.sqlite',
      );
      var store = MemorySqlStore(NativeDatabase(file));
      addTearDown(() async {
        await store.close();
        await file.delete();
        await directory.delete();
      });
      final initial = await store.startWater(seed: 2, tier: WaterTier.starter);
      final puzzle = initial.replay().puzzle;
      final firstMove = WaterAction.pour(puzzle.solution.first);
      final first = await store.saveWater(initial, firstMove);
      expect(
        (await store.saveWater(initial, firstMove)).revision,
        first.revision,
      );
      await expectLater(
        store.saveWater(initial, const WaterAction.restart()),
        throwsA(isA<WaterSessionConflict>()),
      );
      await store.close();
      store = MemorySqlStore(NativeDatabase(file));
      var restored = (await store.activeWater())!;
      expect(restored.replay().board.tubes, first.replay().board.tubes);
      restored = await store.saveWater(restored, const WaterAction.undo());
      expect(restored.replay().moves, 1);
      expect(restored.replay().board.tubes, puzzle.start.tubes);
      restored = await store.saveWater(restored, const WaterAction.restart());
      expect(restored.replay().moves, 0);
      for (final pour in puzzle.solution) {
        restored = await store.saveWater(restored, WaterAction.pour(pour));
      }
      await store.close();
      store = MemorySqlStore(NativeDatabase(file));
      expect(await store.activeWater(), isNull);
      expect((await store.latestWaterResult())!.replay().points, 100);
    },
  );

  test(
    'backup reproduces legal pours and rejects history with foreign actions',
    () async {
      final source = MemorySqlStore(NativeDatabase.memory());
      final target = MemorySqlStore(NativeDatabase.memory());
      addTearDown(source.close);
      addTearDown(target.close);
      final initial = await source.startWater(
        seed: 12,
        tier: WaterTier.standard,
      );
      final first = await source.saveWater(
        initial,
        WaterAction.pour(initial.replay().puzzle.solution.first),
      );
      final file = ProgressBackup.decode(
        (await source.exportProgress()).encode(),
      );
      expect(file.version, 4);
      expect(file.coveredGames, contains(WaterPuzzle.gameId));
      await target.restoreProgress(file, RestoreMode.replace);
      expect(
        (await target.activeWater())!.replay().board.tubes,
        first.replay().board.tubes,
      );
      expect(
        () => WaterSession.decode({...first.toRow(), 'history': 'U'}),
        throwsFormatException,
      );
      expect(
        () => WaterSession.decode({...first.toRow(), 'completedMs': 1}),
        throwsFormatException,
      );
    },
  );
}
