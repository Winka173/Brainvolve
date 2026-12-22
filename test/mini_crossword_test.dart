import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/language/mini_crossword_rules.dart';
import 'package:cognivia/games/language/mini_crossword_screen.dart';
import 'package:cognivia/games/language/mini_crossword_session.dart';
import 'package:cognivia/games/language/word_builder_rules.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:cognivia/games/framework/play/play.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'language_seeds.dart';

/// Independent check of a crossword layout: letters agree where words cross,
/// every word crosses another, and each maximal run of filled cells in a row
/// or column of length 2+ is exactly one entry.
void _checkLayout(CrosswordPuzzle p) {
  final grid = <(int, int), String>{};
  for (final e in p.entries) {
    for (final (i, cell) in e.cells.indexed) {
      final had = grid[cell];
      expect(had == null || had == e.letters[i], isTrue);
      grid[cell] = e.letters[i];
      expect(cell.$1 >= 0 && cell.$1 < p.rows, isTrue);
      expect(cell.$2 >= 0 && cell.$2 < p.cols, isTrue);
    }
  }
  final starts = {for (final e in p.entries) (e.row, e.col, e.across)};
  for (final across in [true, false]) {
    for (var a = 0; a < (across ? p.rows : p.cols); a++) {
      var run = <(int, int)>[];
      void close() {
        if (run.length >= 2) {
          final first = run.first;
          expect(
            starts.contains((first.$1, first.$2, across)),
            isTrue,
            reason: 'stray run at $first',
          );
          final e = p.entries.firstWhere(
            (e) => e.row == first.$1 && e.col == first.$2 && e.across == across,
          );
          expect(e.letters.length, run.length);
        }
        run = [];
      }

      for (var b = 0; b <= (across ? p.cols : p.rows); b++) {
        final cell = across ? (a, b) : (b, a);
        if (grid.containsKey(cell)) {
          run.add(cell);
        } else {
          close();
        }
      }
    }
  }
  if (p.entries.length > 1) {
    for (final e in p.entries) {
      final others = {
        for (final o in p.entries)
          if (o != e) ...o.cells,
      };
      expect(e.cells.any(others.contains), isTrue, reason: e.clue.answer);
    }
  }
}

void main() {
  test('crosswords are valid layouts with distinct answers', () {
    for (final language in MiniCrosswordDeck.languages) {
      for (final tier in MiniCrosswordTier.values) {
        for (var seed = 1; seed <= seedsFor(language, 500); seed++) {
          final deck = MiniCrosswordDeck(
            seed: seed,
            tier: tier,
            language: language,
          );
          expect(deck.puzzles, hasLength(tier.rounds));
          final answers = <String>[];
          for (final p in deck.puzzles) {
            expect(p.entries, hasLength(tier.words));
            expect(p.rows, lessThanOrEqualTo(MiniCrosswordDeck.maxSide));
            expect(p.cols, lessThanOrEqualTo(MiniCrosswordDeck.maxSide));
            _checkLayout(p);
            answers.addAll(p.entries.map((e) => e.clue.answer));
          }
          expect(answers.toSet(), hasLength(answers.length));
        }
      }
    }
  });

  test('filling, deleting and checking score words', () {
    final deck = MiniCrosswordDeck(
      seed: 4,
      tier: MiniCrosswordTier.standard,
      language: WordLanguage.english,
    );
    final run = MiniCrosswordRun(deck);
    expect(run.canApply(MiniCrosswordRun.checkAction), isFalse);
    void fill() {
      for (var i = 0; i < run.puzzle.entries.length; i++) {
        run.apply('$i');
        for (final (j, l) in run.entry.letters.indexed) {
          if (!run.fills.containsKey(run.entry.cells[j])) run.apply(l);
        }
      }
    }

    fill();
    // Change the last letter of the last word.
    run.apply(MiniCrosswordRun.deleteAction);
    run.apply(run.keyboard.firstWhere((l) => l != run.entry.letters.last));
    expect(run.apply(MiniCrosswordRun.checkAction), isTrue);
    final right = run.puzzle.entries.where(run.entryRight).length;
    expect(right, lessThan(run.puzzle.entries.length));
    expect(run.correct, isFalse);
    run.apply(MiniCrosswordRun.advanceAction);
    fill();
    run.apply(MiniCrosswordRun.checkAction);
    expect(run.correct, isTrue);
    expect(
      run.points,
      (100 * (right + run.puzzle.entries.length) / run.totalWords).round(),
    );
  });

  test('snapshots restore and history scores', () async {
    final source = MemorySqlStore(NativeDatabase.memory());
    final target = MemorySqlStore(NativeDatabase.memory());
    addTearDown(source.close);
    addTearDown(target.close);
    var active = await source.startMiniCrossword(
      seed: 17,
      tier: MiniCrosswordTier.starter,
      language: WordLanguage.vietnamese,
    );
    active = await source.saveMiniCrossword(active, '1', activeMs: 20);
    final checkpoint = active;
    final backup = ProgressBackup.decode(
      (await source.exportProgress()).encode(),
    );
    expect(backup.version, 18);
    expect(backup.coversAllGames, isTrue);
    await target.restoreProgress(backup, RestoreMode.merge);
    active = (await target.activeMiniCrossword())!;
    expect(active.toRow(), checkpoint.toRow());
    expect(active.replay().selected, 1);
    final puzzle = active.replay().puzzle;
    for (var i = 0; i < puzzle.entries.length; i++) {
      active = await target.saveMiniCrossword(active, '$i', activeMs: 30);
      final run = active.replay();
      for (final (j, l) in run.entry.letters.indexed) {
        if (run.fills.containsKey(run.entry.cells[j])) continue;
        active = await target.saveMiniCrossword(active, l, activeMs: 30);
      }
    }
    active = await target.saveMiniCrossword(
      active,
      MiniCrosswordRun.checkAction,
      activeMs: 40,
    );
    expect(active.completedMs, isNotNull);
    final entries = (await target.completedHistory(
      game: GameDefinition.miniCrossword,
    )).entries;
    expect(entries.single.score, 100);
    final row = MiniCrosswordSession(
      id: '2' * 32,
      seed: 43,
      tier: MiniCrosswordTier.starter,
      language: WordLanguage.english,
      actions: '1',
      activeMs: 37,
    ).toRow();
    for (final patch in [
      {'actions': '9'},
      {'actions': '.'},
      {'actions': '<'},
      {'language': 'unknown'},
      {'scoreVersion': 0},
      {'revision': 6},
    ]) {
      expect(
        () => MiniCrosswordSession.decode({...row, ...patch}),
        throwsFormatException,
        reason: '$patch',
      );
    }
  });

  testWidgets('Vietnamese practice at 200% and 320 px fills and checks', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final store = MemorySqlStore(NativeDatabase.memory());
    addTearDown(store.close);
    await tester.binding.setSurfaceSize(const Size(320, 3000));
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
        home: MiniCrosswordScreen(initialSeed: 61, store: store),
      ),
    );
    await tester.pumpAndSettle();
    Future<void> tap(Finder f) async {
      await tester.ensureVisible(f.first);
      await tester.tap(f.first);
      await tester.pumpAndSettle();
    }

    await tap(find.text(copy.tutorial));
    final run = MiniCrosswordRun(
      MiniCrosswordDeck.practice(WordLanguage.vietnamese),
    );
    for (var i = 0; i < run.puzzle.entries.length; i++) {
      run.apply('$i');
      await tap(
        find.descendant(
          of: find.byType(PlayPad),
          matching: find.text('${i + 1}'),
        ),
      );
      for (final (j, l) in run.entry.letters.indexed) {
        if (run.fills.containsKey(run.entry.cells[j])) continue;
        run.apply(l);
        await tap(find.bySemanticsLabel(copy.wordGuessKey(l.toUpperCase())));
      }
    }
    await tap(find.text(copy.miniCrosswordCheck));
    expect(find.text(copy.miniCrosswordSolved), findsWidgets);
    expect(tester.takeException(), isNull);
    semantics.dispose();
  });
}
