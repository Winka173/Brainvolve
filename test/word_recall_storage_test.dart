import 'package:cognivia/core/storage/game_history.dart';
import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/language/word_builder_rules.dart';
import 'package:cognivia/games/memory/word_recall_rules.dart';
import 'package:cognivia/games/memory/word_recall_session.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('v18 preserves spelling, order, language and recall stage', () async {
    final source = MemorySqlStore(NativeDatabase.memory());
    final target = MemorySqlStore(NativeDatabase.memory());
    addTearDown(source.close);
    addTearDown(target.close);
    var session = await source.startWordRecall(
      seed: 21,
      tier: WordRecallTier.standard,
      language: WordLanguage.vietnamese,
    );
    final original = session.replay().words;
    for (final action in [
      WordRecallRun.hideAction,
      WordRecallRun.beginAction,
      original.last,
    ]) {
      session = await source.saveWordRecall(
        session,
        action,
        activeMs: session.activeMs + 200,
      );
    }
    final archive = ProgressBackup.decode(
      (await source.exportProgress()).encode(),
    );
    expect(archive.version, 18);
    expect(archive.wordRecallSessions!.single.toRow(), session.toRow());
    await target.restoreProgress(archive, RestoreMode.merge);
    var active = (await target.activeWordRecall())!;
    expect(active.toRow(), session.toRow());
    expect(active.replay().phase, WordRecallPhase.recall);
    expect(active.replay().entered, [original.last]);
    while (active.completedMs == null) {
      final run = active.replay();
      final next = switch (run.phase) {
        WordRecallPhase.read => WordRecallRun.hideAction,
        WordRecallPhase.delay => WordRecallRun.beginAction,
        WordRecallPhase.recall =>
          run.words.where((word) => !run.entered.contains(word)).lastOrNull ??
              WordRecallRun.finishAction,
        WordRecallPhase.review => WordRecallRun.advanceAction,
      };
      active = await target.saveWordRecall(
        active,
        next,
        activeMs: active.activeMs + 30,
      );
    }
    final history = (await target.completedHistory(
      game: GameDefinition.wordRecall,
    )).entries.single;
    expect(history.score, 100);
    expect(history.activeMs, active.activeMs);
    expect(history.variant, HistoryVariant.vietnameseWords);
    expect(
      () => WordRecallSession.decode({...session.toRow(), 'actions': '!?'}),
      throwsFormatException,
    );
    expect(
      () => WordRecallSession.decode({
        ...session.toRow(),
        'actions': ['!', '?', original.last, original.last],
        'revision': 4,
      }),
      throwsFormatException,
    );
  });
}
