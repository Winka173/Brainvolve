import 'dart:io';

import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/features/garden/garden_layout.dart';
import 'package:cognivia/features/garden/garden_store.dart';
import 'package:cognivia/games/memory/memory_grid_rules.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'placement prevents edge overflow, collisions and inventory overspending',
    () {
      final start = GardenLayout(const []);
      const edge = (row: 0, column: 5);
      const illegal = (decor: GardenDecor.pond, anchor: edge, turned: false);
      expect(
        start.place(illegal, unlockedSkills: 3).error,
        GardenEditError.outOfBounds,
      );
      final vertical = (decor: GardenDecor.pond, anchor: edge, turned: true);
      expect(
        start.place(vertical, unlockedSkills: 2).error,
        GardenEditError.unavailable,
      );
      final pond = start.place(vertical, unlockedSkills: 3).layout!;
      expect(pond.at((row: 1, column: 5)), vertical);
      expect(pond.available(GardenDecor.pond, 3), 0);
      final fern = (
        decor: GardenDecor.fern,
        anchor: (row: 1, column: 5),
        turned: false,
      );
      expect(
        pond.place(fern, unlockedSkills: 3).error,
        GardenEditError.occupied,
      );
      expect(
        pond.place(fern, unlockedSkills: 3, replace: edge).error,
        GardenEditError.unavailable,
      );
      expect(GardenLayout.decode(pond.toRows()).placements, [vertical]);
      expect(
        () => GardenLayout.decode([pond.toRows().single, pond.toRows().single]),
        throwsFormatException,
      );
    },
  );

  test(
    'durable layouts, skill unlocks and undo survive restart and stale edits',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'cognivia-garden-',
      );
      final path = File.fromUri(directory.uri.resolve('garden.sqlite'));
      var store = MemorySqlStore(NativeDatabase(path));
      addTearDown(() async {
        await store.close();
        await path.delete();
        await directory.delete();
      });
      final first = await store.openGarden();
      expect(first.skills, 0);
      final fern = (
        decor: GardenDecor.fern,
        anchor: (row: 0, column: 2),
        turned: false,
      );
      final placed = await store.saveGarden(first, GardenLayout([fern]));
      expect(placed.layout.placements, [fern]);
      await expectLater(
        store.saveGarden(first, GardenLayout(const [])),
        throwsA(isA<GardenLayoutConflict>()),
      );
      var memory = await store.start(
        seed: 17,
        tier: MemoryTier.starter,
        selfPaced: true,
      );
      expect((await store.openGarden()).skills, 0);
      while (!memory.isComplete) {
        memory = await store.saveAnswer(memory, memory.toRun().board.targets);
      }
      final earned = await store.openGarden();
      expect(earned.skills, 1);
      expect(earned.layout.available(GardenDecor.flowers, earned.skills), 2);
      await store.close();
      store = MemorySqlStore(NativeDatabase(path));
      final recovered = await store.openGarden();
      expect(recovered.layout.placements, [fern]);
      expect(recovered.skills, 1);
      expect((await store.undoGarden(recovered)).layout.placements, isEmpty);
      await store.restoreProgress(
        ProgressBackup(const []),
        RestoreMode.replace,
      );
      expect((await store.openGarden()).skills, 1);
      expect((await store.openGarden()).previous, isNull);
    },
  );
}
