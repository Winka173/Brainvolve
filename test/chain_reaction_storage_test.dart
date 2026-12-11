import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/problem_solving/chain_reaction_rules.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('v18 restores turned arrows mid-board', () async {
    final source = MemorySqlStore(NativeDatabase.memory());
    final target = MemorySqlStore(NativeDatabase.memory());
    addTearDown(source.close);
    addTearDown(target.close);
    var session = await source.startChainReaction(
      seed: 61,
      tier: ChainReactionTier.standard,
    );
    var elapsed = 0;
    Future<void> send(MemorySqlStore store, String action) async {
      elapsed += 40;
      session = await store.saveChainReaction(
        session,
        action,
        activeMs: elapsed,
      );
    }

    final board = session.replay().board;
    final free = board.turnable.indexOf(true);
    await send(source, ChainReactionRun.turnAction(free));
    final archive = ProgressBackup.decode(
      (await source.exportProgress()).encode(),
    );
    await target.restoreProgress(archive, RestoreMode.merge);
    session = (await target.activeChainReaction())!;
    expect(archive.version, 18);
    expect(archive.chainReactionSessions!.single.toRow(), session.toRow());
    expect(session.replay().arrows[free], (board.start[free] + 1) % 4);
    for (var round = 0; round < ChainReactionTier.standard.rounds; round++) {
      if (round > 0) await send(target, ChainReactionRun.advanceAction);
      final b = session.replay().board;
      final want = b.arrangements.firstWhere(b.clears);
      for (var i = 0; i < want.length; i++) {
        while (session.replay().arrows[i] != want[i]) {
          await send(target, ChainReactionRun.turnAction(i));
        }
      }
      await send(target, ChainReactionRun.fireAction);
      expect(session.replay().correct, isTrue);
    }
    expect(session.replay().complete, isTrue);
    final history = (await target.completedHistory(
      game: GameDefinition.chainReaction,
    )).entries.single;
    expect(history.score, 100);
  });
}
