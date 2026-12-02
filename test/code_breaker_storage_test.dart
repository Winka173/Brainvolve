import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/logic/code_breaker_rules.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'v18 recovers a partial code and computes the score from durable guesses',
    () async {
      final source = MemorySqlStore(NativeDatabase.memory());
      addTearDown(source.close);
      var active = await source.startCodeBreaker(
        seed: 61,
        tier: CodeBreakerTier.starter,
      );
      final puzzle = active.replay().puzzle;
      final excluded = {
        puzzle.secret,
        ...puzzle.clues.map((item) => item.code),
      };
      final missed = CodeBreakerPuzzle.legalCodes(
        puzzle.tier,
      ).firstWhere((code) => !excluded.contains(code));
      for (final action in [
        ...missed.split(''),
        CodeBreakerRun.submitAction,
        puzzle.secret[0],
      ]) {
        active = await source.saveCodeBreaker(
          active,
          action,
          activeMs: active.activeMs + 10,
        );
      }
      final archive = ProgressBackup.decode(
        (await source.exportProgress()).encode(),
      );
      expect(archive.version, 18);
      expect(archive.codeBreakerSessions!.single.toRow(), active.toRow());
      final target = MemorySqlStore(NativeDatabase.memory());
      addTearDown(target.close);
      await target.restoreProgress(archive, RestoreMode.merge);
      var recovered = (await target.activeCodeBreaker())!;
      expect(recovered.toRow(), active.toRow());
      expect(recovered.replay().draft, puzzle.secret[0]);
      expect(recovered.replay().guesses.single.code, missed);
      for (final action in [
        ...puzzle.secret.substring(1).split(''),
        CodeBreakerRun.submitAction,
      ]) {
        recovered = await target.saveCodeBreaker(
          recovered,
          action,
          activeMs: recovered.activeMs + 25,
        );
      }
      final history = (await target.completedHistory(
        game: GameDefinition.codeBreaker,
      )).entries.single;
      expect(history.score, 85);
      expect(history.activeMs, recovered.activeMs);
    },
  );
}
