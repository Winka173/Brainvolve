import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/problem_solving/circuit_puzzle_rules.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('v18 restores switch settings mid-circuit', () async {
    final source = MemorySqlStore(NativeDatabase.memory());
    final target = MemorySqlStore(NativeDatabase.memory());
    addTearDown(source.close);
    addTearDown(target.close);
    var session = await source.startCircuitPuzzle(
      seed: 61,
      tier: CircuitPuzzleTier.standard,
    );
    var elapsed = 0;
    Future<void> send(MemorySqlStore store, String action) async {
      elapsed += 40;
      session = await store.saveCircuitPuzzle(
        session,
        action,
        activeMs: elapsed,
      );
    }

    await send(source, CircuitPuzzleRun.switchAction(1));
    final archive = ProgressBackup.decode(
      (await source.exportProgress()).encode(),
    );
    await target.restoreProgress(archive, RestoreMode.merge);
    session = (await target.activeCircuitPuzzle())!;
    expect(archive.version, 18);
    expect(archive.circuitPuzzleSessions!.single.toRow(), session.toRow());
    expect(session.replay().on, [false, true, false]);
    for (var round = 0; round < CircuitPuzzleTier.standard.rounds; round++) {
      if (round > 0) await send(target, CircuitPuzzleRun.advanceAction);
      final circuit = session.replay().circuit;
      final solution = CircuitPuzzleDeck.settings(
        circuit.switches,
      ).firstWhere(circuit.meets);
      for (var s = 0; s < circuit.switches; s++) {
        if (session.replay().on[s] != solution[s]) {
          await send(target, CircuitPuzzleRun.switchAction(s));
        }
      }
      await send(target, CircuitPuzzleRun.checkAction);
      expect(session.replay().correct, isTrue);
    }
    expect(session.replay().complete, isTrue);
    final history = (await target.completedHistory(
      game: GameDefinition.circuitPuzzle,
    )).entries.single;
    expect(history.score, 100);
  });
}
