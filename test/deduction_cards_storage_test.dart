import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/logic/deduction_cards_rules.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'v18 preserves a later clue, its active candidates and partial selection',
    () async {
      final source = MemorySqlStore(NativeDatabase.memory());
      addTearDown(source.close);
      var session = await source.startDeductionCards(
        seed: 61,
        tier: DeductionCardsTier.advanced,
      );
      while (session.replay().clueIndex == 0) {
        session = await source.saveDeductionCards(
          session,
          _next(session.replay()),
          activeMs: session.activeMs + 10,
        );
      }
      session = await source.saveDeductionCards(
        session,
        _next(session.replay()),
        activeMs: session.activeMs + 11,
      );
      final archive = ProgressBackup.decode(
        (await source.exportProgress()).encode(),
      );
      final target = MemorySqlStore(NativeDatabase.memory());
      addTearDown(target.close);
      await target.restoreProgress(archive, RestoreMode.merge);
      var recovered = (await target.activeDeductionCards())!;
      expect(archive.version, 18);
      expect(archive.deductionCardsSessions!.single.toRow(), session.toRow());
      expect(recovered.replay().clueIndex, 1);
      expect(recovered.replay().available, session.replay().available);
      expect(recovered.replay().selected, session.replay().selected);
      while (recovered.completedMs == null) {
        recovered = await target.saveDeductionCards(
          recovered,
          _next(recovered.replay()),
          activeMs: recovered.activeMs + 12,
        );
      }
      final history = (await target.completedHistory(
        game: GameDefinition.deductionCards,
      )).entries.single;
      expect(history.score, 100);
      expect(history.activeMs, recovered.activeMs);
    },
  );
}

String _next(DeductionCardsRun run) {
  if (run.reviewing) return DeductionCardsRun.advanceAction;
  final pending = run.available
      .where(
        (index) =>
            !run.clue.accepts(run.puzzle.cards[index]) &&
            !run.selected.contains(index),
      )
      .firstOrNull;
  return pending == null
      ? DeductionCardsRun.gradeAction
      : DeductionCardsRun.select(pending);
}
