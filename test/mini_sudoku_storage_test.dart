import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/logic/mini_sudoku_rules.dart';
import 'package:cognivia/games/logic/mini_sudoku_session.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'backup restores pencil marks and persists an independently replayed score',
    () async {
      final source = MemorySqlStore(NativeDatabase.memory());
      final target = MemorySqlStore(NativeDatabase.memory());
      addTearDown(source.close);
      addTearDown(target.close);
      final first = await source.startSudoku(seed: 39, size: SudokuSize.mini);
      final puzzle = first.replay().puzzle;
      final open = puzzle.givens.indexOf(0);
      final note = SudokuMove(SudokuMoveKind.note, open, 3);
      final saved = await source.saveSudoku(first, note, activeMs: 230);
      expect(
        (await source.saveSudoku(first, note, activeMs: 230)).toRow(),
        saved.toRow(),
      );
      await expectLater(
        source.saveSudoku(
          first,
          SudokuMove(SudokuMoveKind.note, puzzle.givens.lastIndexOf(0), 3),
          activeMs: 230,
        ),
        throwsA(isA<SudokuSessionConflict>()),
      );
      final archive = ProgressBackup.decode(
        (await source.exportProgress()).encode(),
      );
      expect(archive.version, 18);
      expect(archive.coversAllGames, isTrue);
      await target.restoreProgress(archive, RestoreMode.merge);
      var recovered = (await target.activeSudoku())!;
      expect(recovered.toRow(), saved.toRow());
      expect(recovered.replay().notesAt(open), {3});
      recovered = await target.saveSudoku(
        recovered,
        SudokuMove.hint(open),
        activeMs: 350,
      );
      for (final (index, digit) in puzzle.solution.indexed) {
        if (index == open || puzzle.givens[index] != 0) continue;
        recovered = await target.saveSudoku(
          recovered,
          SudokuMove(SudokuMoveKind.place, index, digit),
          activeMs: recovered.activeMs + 10,
        );
      }
      expect(await target.activeSudoku(), isNull);
      expect((await target.latestSudoku())!.toRow(), recovered.toRow());
      final history = (await target.completedHistory(
        game: GameDefinition.sudoku,
      )).entries;
      expect(history.single.score, 92);
      expect(history.single.activeMs, recovered.activeMs);
      expect(recovered.replay().hints, 1);
    },
  );

  test('decoder rejects invalid moves, lengths and completion flags', () {
    final row = SudokuSession(
      id: 'e' * 32,
      seed: 39,
      size: SudokuSize.mini,
      actions: '',
      activeMs: 10,
    ).toRow();
    for (final patch in [
      {'actions': 'x', 'revision': 0},
      {'actions': '0zz1', 'revision': 1},
      {'actions': '1999', 'revision': 1},
      {'completedMs': 50},
      {'tier': 'unknown'},
    ]) {
      expect(
        () => SudokuSession.decode({...row, ...patch}),
        throwsFormatException,
      );
    }
  });
}
