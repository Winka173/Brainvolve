import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/language/sentence_order_rules.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('v18 restores the content language and placed fragments', () async {
    final source = MemorySqlStore(NativeDatabase.memory());
    final target = MemorySqlStore(NativeDatabase.memory());
    addTearDown(source.close);
    addTearDown(target.close);
    var session = await source.startSentenceOrder(
      seed: 61,
      tier: SentenceOrderTier.starter,
    );
    var elapsed = 0;
    Future<void> send(MemorySqlStore store, String action) async {
      elapsed += 60;
      session = await store.saveSentenceOrder(
        session,
        action,
        activeMs: elapsed,
      );
    }

    await send(source, ContentLanguage.vietnamese.action);
    await send(source, SentenceOrderRun.pieceAction(1));
    await send(source, SentenceOrderRun.pieceAction(0));
    final archive = ProgressBackup.decode(
      (await source.exportProgress()).encode(),
    );
    await target.restoreProgress(archive, RestoreMode.merge);
    session = (await target.activeSentenceOrder())!;
    expect(archive.version, 18);
    expect(archive.sentenceOrderSessions!.single.toRow(), session.toRow());
    expect(session.replay().language, ContentLanguage.vietnamese);
    expect(session.replay().placed, [1, 0]);
    await send(target, SentenceOrderRun.undoAction);
    await send(target, SentenceOrderRun.undoAction);
    for (var round = 0; round < SentenceOrderTier.starter.rounds; round++) {
      if (round > 0) await send(target, SentenceOrderRun.advanceAction);
      final p = session.replay().puzzle;
      final used = <int>{};
      for (final piece in p.item.fragments) {
        final i = [
          for (var k = 0; k < p.shuffled.length; k++)
            if (p.shuffled[k] == piece && !used.contains(k)) k,
        ].first;
        used.add(i);
        await send(target, SentenceOrderRun.pieceAction(i));
      }
      await send(target, SentenceOrderRun.checkAction);
      expect(session.replay().correct, isTrue);
    }
    expect(session.replay().complete, isTrue);
    final history = (await target.completedHistory(
      game: GameDefinition.sentenceOrder,
    )).entries.single;
    expect(history.score, 100);
  });
}
