import 'package:characters/characters.dart';
import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/language/word_builder_rules.dart';
import 'package:cognivia/games/language/word_grid_rules.dart';
import 'package:cognivia/games/language/word_grid_session.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

/// A path spelling [word] on [board], found by brute force.
List<int> pathFor(WordGridBoard board, String word) {
  final letters = word.characters.toList();
  List<int>? found;
  bool walk(List<int> at) {
    if (at.length == letters.length) {
      found = at;
      return true;
    }
    for (var next = 0; next < board.letters.length; next++) {
      if (!at.contains(next) &&
          board.letters[next] == letters[at.length] &&
          (at.isEmpty || board.adjacent(at.last, next)) &&
          walk([...at, next])) {
        return true;
      }
    }
    return false;
  }

  walk([]);
  return found!;
}

void main() {
  test(
    'snapshots restore an unfinished Vietnamese trace and score history',
    () async {
      final source = MemorySqlStore(NativeDatabase.memory());
      final target = MemorySqlStore(NativeDatabase.memory());
      addTearDown(source.close);
      addTearDown(target.close);
      var active = await source.startWordGrid(
        seed: 41,
        tier: WordGridTier.starter,
        language: WordLanguage.vietnamese,
      );
      final board = active.replay().board;
      final first = (board.words.toList()..sort()).first;
      final path = pathFor(board, first);
      active = await source.saveWordGrid(
        active,
        WordGridRun.cellAction(path.first),
        activeMs: 90,
      );
      final checkpoint = active;
      final backup = ProgressBackup.decode(
        (await source.exportProgress()).encode(),
      );
      expect(backup.version, 18);
      expect(backup.coversAllGames, isTrue);
      await target.restoreProgress(backup, RestoreMode.merge);
      active = (await target.activeWordGrid())!;
      expect(active.toRow(), checkpoint.toRow());
      expect(active.language, WordLanguage.vietnamese);
      expect(active.replay().pending, [path.first]);

      while (active.completedMs == null) {
        final run = active.replay();
        if (run.reviewing) {
          active = await target.saveWordGrid(
            active,
            WordGridRun.advanceAction,
            activeMs: active.activeMs,
          );
          continue;
        }
        if (run.pending.isNotEmpty) {
          active = await target.saveWordGrid(
            active,
            WordGridRun.clearAction,
            activeMs: active.activeMs,
          );
        }
        final words = (run.board.words.toList()..sort()).take(run.tier.goal);
        for (final word in words) {
          for (final cell in pathFor(run.board, word)) {
            active = await target.saveWordGrid(
              active,
              WordGridRun.cellAction(cell),
              activeMs: active.activeMs + 5,
            );
          }
          active = await target.saveWordGrid(
            active,
            WordGridRun.submitAction,
            activeMs: active.activeMs + 5,
          );
        }
        active = await target.saveWordGrid(
          active,
          WordGridRun.finishAction,
          activeMs: active.activeMs + 5,
        );
      }
      expect(await target.activeWordGrid(), isNull);
      final entries = (await target.completedHistory(
        game: GameDefinition.wordGrid,
      )).entries;
      expect(entries.single.score, 100);
    },
  );

  test('checkpoint validation rejects broken traces and fields', () {
    final row = WordGridSession(
      id: 'b' * 32,
      seed: 43,
      tier: WordGridTier.starter,
      language: WordLanguage.english,
      actions: 'A',
      activeMs: 37,
    ).toRow();
    for (final patch in [
      {'actions': 'Z'},
      {'actions': '.'},
      {'actions': 'AA'},
      {'language': 'unknown'},
      {'completedMs': 30},
      {'scoreVersion': 0},
      {'revision': 6},
    ]) {
      expect(
        () => WordGridSession.decode({...row, ...patch}),
        throwsFormatException,
        reason: '$patch',
      );
    }
  });
}
