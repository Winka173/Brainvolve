import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/math/division_master_rules.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'v18 restores both numeric drafts, the active field, and exact score',
    () async {
      final source = MemorySqlStore(NativeDatabase.memory());
      final target = MemorySqlStore(NativeDatabase.memory());
      addTearDown(source.close);
      addTearDown(target.close);
      var session = await source.startDivisionMaster(
        seed: 61,
        tier: DivisionMasterTier.advanced,
      );
      final first = session.replay().question;
      const moveToRemainder = DivisionMasterRun.remainderAction;
      const check = DivisionMasterRun.checkAction;
      const next = DivisionMasterRun.advanceAction;
      final correctFirstDigits = '${first.quotient}';
      final wrongRemainder = '${first.remainder + 1}';
      for (final action in [
        ...correctFirstDigits.split(''),
        moveToRemainder,
        ...wrongRemainder.split(''),
      ]) {
        session = await source.saveDivisionMaster(
          session,
          action,
          activeMs: session.activeMs + 80,
        );
      }
      final backup = ProgressBackup.decode(
        (await source.exportProgress()).encode(),
      );
      await target.restoreProgress(backup, RestoreMode.merge);
      session = (await target.activeDivisionMaster())!;
      expect(backup.version, 18);
      expect(backup.divisionMasterSessions!.single.toRow(), session.toRow());
      expect(
        (
          session.replay().quotientDraft,
          session.replay().remainderDraft,
          session.replay().field,
        ),
        (correctFirstDigits, wrongRemainder, DivisionField.remainder),
      );
      session = await target.saveDivisionMaster(
        session,
        check,
        activeMs: session.activeMs + 80,
      );
      expect(session.replay().correct, isFalse);
      for (final question in session.replay().deck.questions.skip(1)) {
        for (final action in [
          next,
          ...'${question.quotient}'.split(''),
          moveToRemainder,
          ...'${question.remainder}'.split(''),
          check,
        ]) {
          session = await target.saveDivisionMaster(
            session,
            action,
            activeMs: session.activeMs + 80,
          );
        }
      }
      final run = session.replay();
      expect((run.wins, run.quotientsRight, run.remaindersRight), (11, 12, 11));
      final history = (await target.completedHistory(
        game: GameDefinition.divisionMaster,
      )).entries.single;
      expect(history.score, 92);
      expect(history.activeMs, session.activeMs);
    },
  );
}
