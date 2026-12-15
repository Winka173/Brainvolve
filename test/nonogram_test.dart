import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/logic/grid_puzzle.dart';
import 'package:cognivia/games/logic/nonogram_pictures.dart';
import 'package:cognivia/games/logic/nonogram_rules.dart';
import 'package:cognivia/games/logic/nonogram_screen.dart';
import 'package:cognivia/games/logic/nonogram_session.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Independent solver: counts grids (up to 2) whose rows and columns match
/// the clues, by brute force over row patterns with column pruning.
int _solutions(List<List<int>> rows, List<List<int>> cols, int n) {
  List<List<int>> lines(List<int> runs) {
    final out = <List<int>>[];
    for (var mask = 0; mask < 1 << n; mask++) {
      final line = [for (var i = 0; i < n; i++) (mask >> i) & 1];
      final have = nonogramClue(line);
      if (have.length == runs.length &&
          [
            for (var i = 0; i < runs.length; i++) have[i] == runs[i],
          ].every((x) => x)) {
        out.add(line);
      }
    }
    return out;
  }

  final rowLines = rows.map(lines).toList();
  final colLines = cols.map(lines).toList();
  var count = 0;
  void go(int r, List<List<List<int>>> left) {
    if (count > 1) return;
    if (r == n) {
      count++;
      return;
    }
    for (final line in rowLines[r]) {
      final next = <List<List<int>>>[];
      var ok = true;
      for (var c = 0; c < n && ok; c++) {
        final keep = [
          for (final l in left[c])
            if (l[r] == line[c]) l,
        ];
        ok = keep.isNotEmpty;
        next.add(keep);
      }
      if (ok) go(r + 1, next);
    }
  }

  go(0, colLines);
  return count;
}

void main() {
  test('every picture has exactly one solution and real art', () {
    expect(nonogramPictures.where((p) => p.size == 5).length, greaterThan(20));
    expect(nonogramPictures.where((p) => p.size == 8).length, greaterThan(20));
    for (final picture in nonogramPictures) {
      final p = NonogramPuzzle(picture);
      expect(picture.bits.length, p.rows * p.cols);
      expect(
        _solutions(
          [for (var r = 0; r < p.rows; r++) p.rowClue(r)],
          [for (var c = 0; c < p.cols; c++) p.colClue(c)],
          p.rows,
        ),
        1,
        reason: picture.art,
      );
    }
  });

  test('decks pick distinct pictures of the tier size', () {
    for (final tier in NonogramTier.values) {
      for (var seed = 1; seed <= 1000; seed++) {
        final deck = NonogramDeck(seed: seed, tier: tier);
        expect(deck.puzzles, hasLength(tier.rounds));
        expect(
          deck.puzzles.map((p) => p.picture.art).toSet(),
          hasLength(tier.rounds),
        );
        expect(deck.puzzles.every((p) => p.rows == tier.size), isTrue);
      }
    }
  });

  test('crosses count as empty; undo and restart edit the grid', () {
    final run = GridPuzzleRun(NonogramDeck.practice().puzzles);
    final p = run.puzzle;
    for (var i = 0; i < p.rows * p.cols; i++) {
      final taps = p.solution[i] == 1 ? 1 : (i.isEven ? 2 : 0);
      for (var t = 0; t < taps; t++) {
        run.apply(GridPuzzleRun.cellAction(i));
      }
    }
    final filled = run.cells.where((v) => v == 1).length;
    run.apply(GridPuzzleRun.cellAction(0));
    expect(run.apply(GridPuzzleRun.undoAction), isTrue);
    expect(run.cells.where((v) => v == 1).length, filled);
    for (var r = 0; r < p.rows; r++) {
      expect(p.lineDone(run.cells, r, row: true), isTrue);
    }
    run.apply(GridPuzzleRun.checkAction);
    expect(run.correct, isTrue);
    expect(run.points, 100);

    final again = GridPuzzleRun(NonogramDeck.practice().puzzles);
    again.apply(GridPuzzleRun.cellAction(0));
    expect(again.apply(GridPuzzleRun.restartAction), isTrue);
    expect(again.cells.every((v) => v == 0), isTrue);
    again.apply(GridPuzzleRun.checkAction);
    expect(again.correct, isFalse);
    expect(again.points, lessThan(50));
  });

  test('snapshots restore and history scores', () async {
    final source = MemorySqlStore(NativeDatabase.memory());
    final target = MemorySqlStore(NativeDatabase.memory());
    addTearDown(source.close);
    addTearDown(target.close);
    var active = await source.startNonogram(
      seed: 21,
      tier: NonogramTier.starter,
    );
    active = await source.saveNonogram(
      active,
      GridPuzzleRun.cellAction(3),
      activeMs: 20,
    );
    final checkpoint = active;
    final backup = ProgressBackup.decode(
      (await source.exportProgress()).encode(),
    );
    expect(backup.version, 18);
    expect(backup.coversAllGames, isTrue);
    await target.restoreProgress(backup, RestoreMode.merge);
    active = (await target.activeNonogram())!;
    expect(active.toRow(), checkpoint.toRow());
    expect(active.replay().cells[3], 1);
    active = await target.saveNonogram(
      active,
      GridPuzzleRun.undoAction,
      activeMs: 22,
    );
    while (active.completedMs == null) {
      final run = active.replay();
      if (run.reviewing) {
        active = await target.saveNonogram(
          active,
          GridPuzzleRun.advanceAction,
          activeMs: active.activeMs,
        );
        continue;
      }
      for (var i = 0; i < run.puzzle.solution.length; i++) {
        if (run.puzzle.solution[i] == 1) {
          active = await target.saveNonogram(
            active,
            GridPuzzleRun.cellAction(i),
            activeMs: active.activeMs + 1,
          );
        }
      }
      active = await target.saveNonogram(
        active,
        GridPuzzleRun.checkAction,
        activeMs: active.activeMs + 1,
      );
    }
    final entries = (await target.completedHistory(
      game: GameDefinition.nonogram,
    )).entries;
    expect(entries.single.score, 100);
    final row = NonogramSession(
      id: '4' * 32,
      seed: 43,
      tier: NonogramTier.starter,
      actions: '0',
      activeMs: 37,
    ).toRow();
    for (final patch in [
      {'actions': 'z'},
      {'actions': '{'},
      {'scoreVersion': 0},
      {'revision': 6},
    ]) {
      expect(
        () => NonogramSession.decode({...row, ...patch}),
        throwsFormatException,
        reason: '$patch',
      );
    }
  });

  testWidgets('Vietnamese practice at 200% and 320 px solves and reveals art', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final store = MemorySqlStore(NativeDatabase.memory());
    addTearDown(store.close);
    await tester.binding.setSurfaceSize(const Size(320, 1800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    const locale = Locale('vi');
    final copy = lookupAppLocalizations(locale);
    await tester.pumpWidget(
      MaterialApp(
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: ThemeData.dark(),
        home: NonogramScreen(initialSeed: 61, store: store),
      ),
    );
    await tester.pumpAndSettle();
    Future<void> tap(Finder f) async {
      await tester.ensureVisible(f.first);
      await tester.tap(f.first);
      await tester.pumpAndSettle();
    }

    await tap(find.text(copy.tutorial));
    final p = NonogramDeck.practice().puzzles.single;
    for (var i = 0; i < p.solution.length; i++) {
      if (p.solution[i] != 1) continue;
      await tap(
        find.bySemanticsLabel(
          copy.gridCellLabel(i ~/ p.cols + 1, i % p.cols + 1, copy.gridEmpty),
        ),
      );
    }
    await tap(find.text(copy.gridCheck));
    expect(find.text(copy.gridSolved), findsOneWidget);
    expect(find.bySemanticsLabel(copy.nonogramPicture), findsOneWidget);
    expect(tester.takeException(), isNull);
    semantics.dispose();
  });
}
