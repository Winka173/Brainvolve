import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/logic/river_crossing_rules.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'v18 restores reserved seats, shore and effort without refunding undo',
    () async {
      final source = MemorySqlStore(NativeDatabase.memory());
      addTearDown(source.close);
      var active = await source.startRiverCrossing(
        seed: 61,
        tier: RiverCrossingTier.starter,
      );
      final firstRound = active.replay().puzzle;
      final required = _middle(firstRound);
      final cargo = RiverCrossingRun.toggle(required);
      for (final action in '$cargo+u$cargo'.split('')) {
        active = await source.saveRiverCrossing(
          active,
          action,
          activeMs: active.activeMs + 10,
        );
      }
      final archive = ProgressBackup.decode(
        (await source.exportProgress()).encode(),
      );
      final target = MemorySqlStore(NativeDatabase.memory());
      addTearDown(target.close);
      await target.restoreProgress(archive, RestoreMode.merge);
      var recovered = (await target.activeRiverCrossing())!;
      expect(archive.version, 18);
      expect(archive.riverCrossingSessions!.single.toRow(), active.toRow());
      expect(recovered.replay().position, RiverPuzzle.start);
      expect(recovered.replay().effort, 1);
      expect(recovered.replay().aboard(required), isTrue);
      final first = [
        for (var passenger = 0; passenger < 3; passenger++)
          if (passenger != required) passenger,
      ];
      final another = recovered.replay().deck.puzzles[1];
      final middle = _middle(another);
      final second = [
        for (var passenger = 0; passenger < 3; passenger++)
          if (passenger != middle) passenger,
      ];
      for (final action
          in '++${first[0]}+$required+${first[1]}++$required+-$middle++${second[0]}+$middle+${second[1]}++$middle+'
              .split('')) {
        recovered = await target.saveRiverCrossing(
          recovered,
          action,
          activeMs: recovered.activeMs + 10,
        );
      }
      final history = (await target.completedHistory(
        game: GameDefinition.riverCrossing,
      )).entries.single;
      expect(recovered.replay().complete, isTrue);
      expect(history.score, 94);
      expect(history.activeMs, recovered.activeMs);
    },
  );
}

int _middle(RiverPuzzle puzzle) {
  final (a, b) = puzzle.incompatible.first;
  final (c, d) = puzzle.incompatible.last;
  return {a, b}.intersection({c, d}).single;
}
