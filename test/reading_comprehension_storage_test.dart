import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/language/reading_comprehension_rules.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('v18 restores answered rows and the open one', () async {
    final source = MemorySqlStore(NativeDatabase.memory());
    final target = MemorySqlStore(NativeDatabase.memory());
    addTearDown(source.close);
    addTearDown(target.close);
    var session = await source.startReadingComprehension(
      seed: 61,
      tier: ReadingComprehensionTier.advanced,
    );
    var elapsed = 0;
    Future<void> send(MemorySqlStore store, String action) async {
      elapsed += 80;
      session = await store.saveReadingComprehension(
        session,
        action,
        activeMs: elapsed,
      );
    }

    Future<void> answer(MemorySqlStore store, {required bool right}) async {
      if (session.replay().reviewing) {
        await send(store, LanguageChoiceRun.advanceAction);
      }
      final puzzle = session.replay().puzzle;
      await send(
        store,
        LanguageChoiceRun.answerAction(
          right
              ? puzzle.answerIndex
              : (puzzle.answerIndex + 1) % puzzle.optionCount,
        ),
      );
    }

    await send(source, ContentLanguage.vietnamese.action);
    await answer(source, right: true);
    await answer(source, right: false);
    await send(source, LanguageChoiceRun.advanceAction);
    final archive = ProgressBackup.decode(
      (await source.exportProgress()).encode(),
    );
    await target.restoreProgress(archive, RestoreMode.merge);
    session = (await target.activeReadingComprehension())!;
    expect(archive.version, 18);
    expect(
      archive.readingComprehensionSessions!.single.toRow(),
      session.toRow(),
    );
    expect(session.replay().language, ContentLanguage.vietnamese);
    expect(session.replay().round, 2);
    expect(session.replay().totalCorrect, 1);
    for (
      var round = 2;
      round < ReadingComprehensionTier.advanced.rounds;
      round++
    ) {
      await answer(target, right: true);
    }
    expect(session.replay().complete, isTrue);
    final history = (await target.completedHistory(
      game: GameDefinition.readingComprehension,
    )).entries.single;
    expect(history.score, 90);
    expect(history.activeMs, session.activeMs);
  });
}
