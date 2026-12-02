import 'package:cognivia/core/storage/game_history.dart';
import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/language/word_builder_rules.dart';
import 'package:cognivia/games/memory/story_recall_rules.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'v18 preserves Vietnamese scope and earlier answers without revealing the passage',
    () async {
      final source = MemorySqlStore(NativeDatabase.memory());
      final target = MemorySqlStore(NativeDatabase.memory());
      addTearDown(source.close);
      addTearDown(target.close);
      var session = await source.startStoryRecall(
        seed: 21,
        tier: StoryRecallTier.standard,
        language: WordLanguage.vietnamese,
      );
      session = await source.saveStoryRecall(
        session,
        StoryRecallRun.hideAction,
        activeMs: 750,
      );
      session = await source.saveStoryRecall(
        session,
        StoryRecallRun.askAction,
        activeMs: 2750,
      );
      final answer = session.replay().current.answer;
      session = await source.saveStoryRecall(
        session,
        '$answer',
        activeMs: 2900,
      );
      final archive = ProgressBackup.decode(
        (await source.exportProgress()).encode(),
      );
      expect(archive.version, 18);
      await target.restoreProgress(archive, RestoreMode.merge);
      var active = (await target.activeStoryRecall())!;
      expect(active.toRow(), session.toRow());
      expect(active.language, WordLanguage.vietnamese);
      expect(active.replay().phase, StoryRecallPhase.questions);
      expect(active.replay().answers, [answer]);
      expect(active.replay().current.prompt, session.replay().current.prompt);
      while (active.completedMs == null) {
        final run = active.replay();
        final next = switch (run.phase) {
          StoryRecallPhase.read => StoryRecallRun.hideAction,
          StoryRecallPhase.delay => StoryRecallRun.askAction,
          StoryRecallPhase.questions => run.current.answer.toString(),
          StoryRecallPhase.review => StoryRecallRun.advanceAction,
        };
        active = await target.saveStoryRecall(
          active,
          next,
          activeMs: active.activeMs + 11,
        );
      }
      final history = (await target.completedHistory(
        game: GameDefinition.storyRecall,
      )).entries.single;
      expect(history.score, 100);
      expect(history.variant, HistoryVariant.vietnameseWords);
      expect(history.activeMs, active.activeMs);
    },
  );
}
