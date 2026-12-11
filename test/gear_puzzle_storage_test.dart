import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/problem_solving/gear_puzzle_rules.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('v18 restores gear sizes mid-train', () async {
    final source = MemorySqlStore(NativeDatabase.memory());
    final target = MemorySqlStore(NativeDatabase.memory());
    addTearDown(source.close);
    addTearDown(target.close);
    var session = await source.startGearPuzzle(
      seed: 61,
      tier: GearPuzzleTier.standard,
    );
    var elapsed = 0;
    Future<void> send(MemorySqlStore store, String action) async {
      elapsed += 40;
      session = await store.saveGearPuzzle(session, action, activeMs: elapsed);
    }

    await send(source, GearPuzzleRun.slotAction(0));
    await send(source, GearPuzzleRun.idlerAction);
    final archive = ProgressBackup.decode(
      (await source.exportProgress()).encode(),
    );
    await target.restoreProgress(archive, RestoreMode.merge);
    session = (await target.activeGearPuzzle())!;
    expect(archive.version, 18);
    expect(archive.gearPuzzleSessions!.single.toRow(), session.toRow());
    expect(session.replay().teeth, [1, 0, 0]);
    expect(session.replay().idler, isTrue);
    for (var round = 0; round < GearPuzzleTier.standard.rounds; round++) {
      if (round > 0) await send(target, GearPuzzleRun.advanceAction);
      final p = session.replay().puzzle;
      final (teeth, idler) = p.settings.firstWhere((x) => p.meets(x.$1, x.$2));
      for (final (slot, size) in teeth.indexed) {
        while (session.replay().teeth[slot] != size) {
          await send(target, GearPuzzleRun.slotAction(slot));
        }
      }
      if (session.replay().idler != idler) {
        await send(target, GearPuzzleRun.idlerAction);
      }
      await send(target, GearPuzzleRun.checkAction);
      expect(session.replay().correct, isTrue);
    }
    expect(session.replay().complete, isTrue);
    final history = (await target.completedHistory(
      game: GameDefinition.gearPuzzle,
    )).entries.single;
    expect(history.score, 100);
  });
}
