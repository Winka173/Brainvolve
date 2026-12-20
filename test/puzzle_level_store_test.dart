import 'package:drift/native.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/games/framework/puzzle_levels.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('codec key contract used by the store is stable', () {
    // loadPuzzleLevels/completePuzzleLevel share the app_state key shape with
    // loadAppText/saveAppText ('text.' prefix), covered here by the codec.
    final encoded = PuzzleLevelProgressCodec.encode({7, 3});
    expect(PuzzleLevelProgressCodec.decode(encoded), {3, 7});
    expect(PuzzleLevelProgressCodec.keyPrefix, 'levels.');
  });

  test('stars keep the best result and travel in backups', () async {
    final store = MemorySqlStore(NativeDatabase.memory());
    addTearDown(store.close);
    await store.completePuzzleLevel('PRB16', 4, stars: 2);
    await store.completePuzzleLevel('PRB16', 4, stars: 1);
    expect(await store.loadLevelStars('PRB16'), {4: 2});
    final other = MemorySqlStore(NativeDatabase.memory());
    addTearDown(other.close);
    await other.completePuzzleLevel('PRB16', 4, stars: 3);
    await other.restoreProgress(
      await store.exportProgress(),
      RestoreMode.merge,
    );
    expect(await other.loadLevelStars('PRB16'), {4: 3});
    expect(await other.loadPuzzleLevels('PRB16'), {4});
  });
}
