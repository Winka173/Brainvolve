import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/math/prime_hunter_rules.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'v18 preserves both the marked set and factor, and history keeps exact grading',
    () async {
      final source = MemorySqlStore(NativeDatabase.memory());
      final target = MemorySqlStore(NativeDatabase.memory());
      addTearDown(source.close);
      addTearDown(target.close);
      var session = await source.startPrimeHunter(
        seed: 61,
        tier: PrimeHunterTier.advanced,
      );
      final first = session.replay().panel;
      final initialPrime = first.primes.first;
      final initialFactor = first.factors.indexWhere(first.proves);
      session = await source.savePrimeHunter(
        session,
        PrimeHunterRun.cardAction(initialPrime),
        activeMs: 113,
      );
      session = await source.savePrimeHunter(
        session,
        PrimeHunterRun.factorAction(initialFactor),
        activeMs: 219,
      );
      final backup = ProgressBackup.decode(
        (await source.exportProgress()).encode(),
      );
      await target.restoreProgress(backup, RestoreMode.merge);
      session = (await target.activePrimeHunter())!;
      expect(backup.version, 18);
      expect(backup.primeHunterSessions!.single.toRow(), session.toRow());
      expect(session.replay().marked, {initialPrime});
      expect(session.replay().factor, initialFactor);

      Future<void> send(String action) async {
        session = await target.savePrimeHunter(
          session,
          action,
          activeMs: session.activeMs + 100,
        );
      }

      for (var number = 0; number < PrimeHunterTier.advanced.rounds; number++) {
        if (number > 0) await send(PrimeHunterRun.advanceAction);
        final run = session.replay();
        for (final index in run.panel.primes.difference(run.marked)) {
          await send(PrimeHunterRun.cardAction(index));
        }
        if (run.factor == null) {
          await send(
            PrimeHunterRun.factorAction(
              run.panel.factors.lastIndexWhere(run.panel.proves),
            ),
          );
        }
        await send(PrimeHunterRun.checkAction);
      }
      expect(session.replay().complete, isTrue);
      final history = (await target.completedHistory(
        game: GameDefinition.primeHunter,
      )).entries.single;
      expect(history.score, 100);
      expect(history.activeMs, session.activeMs);
    },
  );
}
