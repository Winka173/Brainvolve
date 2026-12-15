import 'package:characters/characters.dart';
import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/language/word_builder_rules.dart';
import 'package:cognivia/games/language/word_guess_rules.dart';
import 'package:cognivia/games/language/word_guess_session.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'snapshots restore a half-typed Vietnamese guess and score history',
    () async {
      final source = MemorySqlStore(NativeDatabase.memory());
      final target = MemorySqlStore(NativeDatabase.memory());
      addTearDown(source.close);
      addTearDown(target.close);
      var active = await source.startWordGuess(
        seed: 29,
        tier: WordGuessTier.starter,
        language: WordLanguage.vietnamese,
      );
      final first = active.replay().answer.characters.first;
      active = await source.saveWordGuess(active, first, activeMs: 40);
      final checkpoint = active;
      final backup = ProgressBackup.decode(
        (await source.exportProgress()).encode(),
      );
      expect(backup.version, 18);
      expect(backup.coversAllGames, isTrue);
      await target.restoreProgress(backup, RestoreMode.merge);
      active = (await target.activeWordGuess())!;
      expect(active.toRow(), checkpoint.toRow());
      expect(active.replay().typing, [first]);
      active = await target.saveWordGuess(
        active,
        WordGuessRun.deleteAction,
        activeMs: 50,
      );
      while (active.completedMs == null) {
        final run = active.replay();
        if (run.reviewing) {
          active = await target.saveWordGuess(
            active,
            WordGuessRun.advanceAction,
            activeMs: active.activeMs,
          );
          continue;
        }
        for (final letter in run.answer.characters) {
          active = await target.saveWordGuess(
            active,
            letter,
            activeMs: active.activeMs + 3,
          );
        }
        active = await target.saveWordGuess(
          active,
          WordGuessRun.submitAction,
          activeMs: active.activeMs + 3,
        );
      }
      final entries = (await target.completedHistory(
        game: GameDefinition.wordGuess,
      )).entries;
      expect(entries.single.score, 100);
    },
  );

  test('checkpoint validation rejects unknown keys and early submits', () {
    final row = WordGuessSession(
      id: 'c' * 32,
      seed: 43,
      tier: WordGuessTier.starter,
      language: WordLanguage.english,
      actions: 'a',
      activeMs: 37,
    ).toRow();
    for (final patch in [
      {'actions': '1'},
      {'actions': '.'},
      {'actions': '<'},
      {'language': 'unknown'},
      {'completedMs': 30},
      {'scoreVersion': 0},
      {'revision': 6},
    ]) {
      expect(
        () => WordGuessSession.decode({...row, ...patch}),
        throwsFormatException,
        reason: '$patch',
      );
    }
  });
}
