import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/math/financial_math_rules.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'v18 preserves unfinished decimal entry and exact currency history',
    () async {
      final source = MemorySqlStore(NativeDatabase.memory());
      final target = MemorySqlStore(NativeDatabase.memory());
      addTearDown(source.close);
      addTearDown(target.close);
      var session = await source.startFinancialMath(
        seed: 61,
        tier: FinancialMathTier.advanced,
      );
      for (final action in ['1', FinancialMathRun.decimalAction]) {
        session = await source.saveFinancialMath(
          session,
          action,
          activeMs: session.activeMs + 113,
        );
      }
      final backup = ProgressBackup.decode(
        (await source.exportProgress()).encode(),
      );
      await target.restoreProgress(backup, RestoreMode.merge);
      session = (await target.activeFinancialMath())!;
      expect(backup.version, 18);
      expect(backup.financialMathSessions!.single.toRow(), session.toRow());
      expect(session.replay().draft, '1.');
      expect(session.replay().enteredCents, isNull);

      Future<void> send(String action) async {
        session = await target.saveFinancialMath(
          session,
          action,
          activeMs: session.activeMs + 101,
        );
      }

      await send(FinancialMathRun.eraseAction);
      await send(FinancialMathRun.eraseAction);
      for (var index = 0; index < FinancialMathTier.advanced.rounds; index++) {
        if (index > 0) await send(FinancialMathRun.advanceAction);
        final cents = session.replay().question.cents;
        final value =
            '${cents ~/ 100}.${(cents % 100).toString().padLeft(2, '0')}';
        for (final action in value.split('')) {
          await send(action);
        }
        await send(FinancialMathRun.checkAction);
      }
      expect(session.replay().complete, isTrue);
      final history = (await target.completedHistory(
        game: GameDefinition.financialMath,
      )).entries.single;
      expect(history.score, 100);
      expect(history.activeMs, session.activeMs);
    },
  );
}
