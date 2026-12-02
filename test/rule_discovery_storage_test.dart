import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/logic/rule_discovery_rules.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'v18 restores an explicit classification and the same examples',
    () async {
      final source = MemorySqlStore(NativeDatabase.memory());
      addTearDown(source.close);
      var active = await source.startRuleDiscovery(
        seed: 61,
        tier: RuleDiscoveryTier.advanced,
      );
      final first = active.replay().puzzle;
      final correct = first.answer.fits(first.profiles.first);
      active = await source.saveRuleDiscovery(
        active,
        RuleDiscoveryRun.classify(0, !correct),
        activeMs: 720,
      );
      final archive = ProgressBackup.decode(
        (await source.exportProgress()).encode(),
      );
      final target = MemorySqlStore(NativeDatabase.memory());
      addTearDown(target.close);
      await target.restoreProgress(archive, RestoreMode.merge);
      var recovered = (await target.activeRuleDiscovery())!;
      expect(archive.version, 18);
      expect(archive.ruleDiscoverySessions!.single.toRow(), active.toRow());
      expect(recovered.replay().response(0), !correct);
      expect(recovered.replay().response(1), isNull);
      expect(recovered.replay().puzzle.examples, first.examples);
      expect(recovered.replay().puzzle.profiles, first.profiles);
      while (recovered.completedMs == null) {
        var run = recovered.replay();
        if (run.reviewing) {
          recovered = await target.saveRuleDiscovery(
            recovered,
            RuleDiscoveryRun.advanceAction,
            activeMs: recovered.activeMs + 10,
          );
          run = recovered.replay();
        }
        for (final (index, profile) in run.puzzle.profiles.indexed) {
          if (run.response(index) != null) continue;
          recovered = await target.saveRuleDiscovery(
            recovered,
            RuleDiscoveryRun.classify(index, run.puzzle.answer.fits(profile)),
            activeMs: recovered.activeMs + 10,
          );
        }
        recovered = await target.saveRuleDiscovery(
          recovered,
          RuleDiscoveryRun.gradeAction,
          activeMs: recovered.activeMs + 10,
        );
      }
      final history = (await target.completedHistory(
        game: GameDefinition.ruleDiscovery,
      )).entries.single;
      expect(recovered.replay().hits, 47);
      expect(recovered.replay().answers, 48);
      expect(history.score, 98);
      expect(history.activeMs, recovered.activeMs);
    },
  );
}
