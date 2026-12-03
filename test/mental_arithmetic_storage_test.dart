import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/math/mental_arithmetic_rules.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('v18 preserves the exact current cue before the final answer', () async {
    final source = MemorySqlStore(NativeDatabase.memory());
    final target = MemorySqlStore(NativeDatabase.memory());
    addTearDown(source.close);
    addTearDown(target.close);
    var session = await source.startMentalArithmetic(
      seed: 61,
      tier: MentalArithmeticTier.advanced,
    );
    const next = MentalArithmeticRun.nextCueAction;
    const check = MentalArithmeticRun.checkAction;
    const advance = MentalArithmeticRun.advanceAction;
    for (var step = 0; step < 3; step++) {
      session = await source.saveMentalArithmetic(
        session,
        next,
        activeMs: session.activeMs + 110,
      );
    }
    final first = session.replay().chain;
    final backup = ProgressBackup.decode(
      (await source.exportProgress()).encode(),
    );
    await target.restoreProgress(backup, RestoreMode.merge);
    session = (await target.activeMentalArithmetic())!;
    expect(backup.version, 18);
    expect(backup.mentalArithmeticSessions!.single.toRow(), session.toRow());
    expect(session.replay().phase, MentalArithmeticPhase.cue);
    expect(session.replay().index, 2);
    expect(session.replay().chain.steps, first.steps);
    for (final (index, chain) in session.replay().deck.chains.indexed) {
      if (index > 0) {
        session = await target.saveMentalArithmetic(
          session,
          advance,
          activeMs: session.activeMs,
        );
      }
      while (session.replay().phase != MentalArithmeticPhase.answer) {
        session = await target.saveMentalArithmetic(
          session,
          next,
          activeMs: session.activeMs + 100,
        );
      }
      final answer = index == 0 ? 0 : chain.answer;
      for (final action in [
        if (answer < 0) MentalArithmeticRun.negativeAction,
        ...'${answer.abs()}'.split(''),
        check,
      ]) {
        session = await target.saveMentalArithmetic(
          session,
          action,
          activeMs: session.activeMs + 90,
        );
      }
    }
    final result = session.replay();
    final history = (await target.completedHistory(
      game: GameDefinition.mentalArithmetic,
    )).entries.single;
    expect(result.hits, 9);
    expect(history.score, 90);
    expect(history.activeMs, session.activeMs);
  });
}
