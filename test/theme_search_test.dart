import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/language/theme_search_rules.dart';
import 'package:cognivia/games/language/theme_search_screen.dart';
import 'package:cognivia/games/language/theme_search_session.dart';
import 'package:cognivia/games/language/word_builder_rules.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:cognivia/games/language/four_groups_rules.dart';
import 'package:flutter_test/flutter_test.dart';

import 'language_seeds.dart';

void main() {
  test(
    'every theme word lies on its straight line in an allowed direction',
    () {
      for (final language in FourGroupsDeck.languages) {
        for (final tier in ThemeSearchTier.values) {
          for (var seed = 1; seed <= seedsFor(language, 500); seed++) {
            final deck = ThemeSearchDeck(
              seed: seed,
              tier: tier,
              language: language,
            );
            expect(deck.boards, hasLength(tier.rounds));
            expect(
              deck.boards.map((b) => b.theme).toSet(),
              hasLength(tier.rounds),
            );
            for (final b in deck.boards) {
              expect(b.letters, hasLength(tier.side * tier.side));
              expect(b.words, hasLength(4));
              for (final w in b.words) {
                expect(
                  w.cells.map((c) => b.letters[c]).join(),
                  ThemeSearchDeck.squash(w.shown),
                );
                expect(b.line(w.cells.first, w.cells.last), w.cells);
                final dr = (w.cells[1] ~/ b.side) - (w.cells[0] ~/ b.side);
                final dc = (w.cells[1] % b.side) - (w.cells[0] % b.side);
                expect(tier.directions, contains((dr, dc)));
              }
            }
          }
        }
      }
    },
  );

  test('selecting either end of a word finds it once', () {
    final deck = ThemeSearchDeck(
      seed: 8,
      tier: ThemeSearchTier.advanced,
      language: WordLanguage.english,
    );
    final run = ThemeSearchRun(deck);
    final words = run.board.words;
    run.apply(ThemeSearchRun.cellAction(words[0].cells.last));
    run.apply(ThemeSearchRun.cellAction(words[0].cells.first));
    expect(run.lastFind, isTrue);
    run.apply(ThemeSearchRun.cellAction(words[0].cells.first));
    run.apply(ThemeSearchRun.cellAction(words[0].cells.last));
    expect(run.lastFind, isFalse);
    // Tapping the same cell twice cancels the selection.
    run.apply(ThemeSearchRun.cellAction(0));
    run.apply(ThemeSearchRun.cellAction(0));
    expect(run.anchor, isNull);
    for (final w in words.skip(1)) {
      run.apply(ThemeSearchRun.cellAction(w.cells.first));
      run.apply(ThemeSearchRun.cellAction(w.cells.last));
    }
    expect(run.correct, isTrue);
    run.apply(ThemeSearchRun.advanceAction);
    run.apply(ThemeSearchRun.finishAction);
    expect(run.points, (100 * 4 / run.totalWords).round());
  });

  test('snapshots restore and history scores', () async {
    final source = MemorySqlStore(NativeDatabase.memory());
    final target = MemorySqlStore(NativeDatabase.memory());
    addTearDown(source.close);
    addTearDown(target.close);
    var active = await source.startThemeSearch(
      seed: 19,
      tier: ThemeSearchTier.starter,
      language: WordLanguage.vietnamese,
    );
    final first = active.replay().board.words.first.cells.first;
    active = await source.saveThemeSearch(
      active,
      ThemeSearchRun.cellAction(first),
      activeMs: 20,
    );
    final checkpoint = active;
    final backup = ProgressBackup.decode(
      (await source.exportProgress()).encode(),
    );
    expect(backup.version, 18);
    expect(backup.coversAllGames, isTrue);
    await target.restoreProgress(backup, RestoreMode.merge);
    active = (await target.activeThemeSearch())!;
    expect(active.toRow(), checkpoint.toRow());
    expect(active.replay().anchor, first);
    active = await target.saveThemeSearch(
      active,
      ThemeSearchRun.cellAction(first),
      activeMs: 25,
    );
    while (active.completedMs == null) {
      final run = active.replay();
      if (run.reviewing) {
        active = await target.saveThemeSearch(
          active,
          ThemeSearchRun.advanceAction,
          activeMs: active.activeMs,
        );
        continue;
      }
      for (final w in run.board.words) {
        for (final c in [w.cells.first, w.cells.last]) {
          active = await target.saveThemeSearch(
            active,
            ThemeSearchRun.cellAction(c),
            activeMs: active.activeMs + 3,
          );
        }
      }
    }
    final entries = (await target.completedHistory(
      game: GameDefinition.themeSearch,
    )).entries;
    expect(entries.single.score, 100);
    final row = ThemeSearchSession(
      id: '3' * 32,
      seed: 43,
      tier: ThemeSearchTier.starter,
      language: WordLanguage.english,
      actions: '0',
      activeMs: 37,
    ).toRow();
    for (final patch in [
      {'actions': '~'},
      {'actions': '-'},
      {'language': 'unknown'},
      {'scoreVersion': 0},
      {'revision': 6},
    ]) {
      expect(
        () => ThemeSearchSession.decode({...row, ...patch}),
        throwsFormatException,
        reason: '$patch',
      );
    }
  });

  test('every language has a practice board', () {
    for (final language in FourGroupsDeck.languages) {
      expect(ThemeSearchDeck.practice(language).boards, hasLength(1));
    }
  });

  testWidgets('Vietnamese practice at 200% and 320 px finds a word by drag', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final store = MemorySqlStore(NativeDatabase.memory());
    addTearDown(store.close);
    await tester.binding.setSurfaceSize(const Size(320, 2000));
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
        home: ThemeSearchScreen(initialSeed: 61, store: store),
      ),
    );
    await tester.pumpAndSettle();
    final start = find.text(copy.tutorial);
    await tester.ensureVisible(start);
    await tester.tap(start);
    await tester.pumpAndSettle();
    final board = ThemeSearchDeck.practice(
      WordLanguage.vietnamese,
    ).boards.single;
    final word = board.words.first;
    Finder cell(int c) => find.bySemanticsLabel(
      copy.wordGridCell(
        c ~/ board.side + 1,
        c % board.side + 1,
        board.letters[c].toUpperCase(),
      ),
    );
    await tester.ensureVisible(cell(word.cells.first));
    final gesture = await tester.startGesture(
      tester.getCenter(cell(word.cells.first)),
    );
    await tester.pump();
    await gesture.moveTo(tester.getCenter(cell(word.cells.last)));
    await gesture.up();
    await tester.pumpAndSettle();
    expect(find.text(copy.wordGridAccepted), findsOneWidget);
    expect(tester.takeException(), isNull);
    semantics.dispose();
  });
}
