import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import '../framework/play/play.dart';
import '../problem_solving/machine_round.dart';
import 'letter_board.dart';
import 'four_groups_rules.dart';
import 'theme_search_rules.dart';
import 'theme_search_session.dart';
import 'language_choice.dart';

class ThemeSearchScreen extends StatelessWidget {
  const ThemeSearchScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final ThemeSearchStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final language = languageForLocale(
      Localizations.localeOf(context),
      FourGroupsDeck.languages,
    );
    return ChoiceTrainingScreen<
      ThemeSearchRun,
      ThemeSearchSession,
      ThemeSearchConflict
    >(
      initialSeed: initialSeed,
      title: copy.themeSearchTitle,
      introduction: copy.themeSearchIntro,
      resultTitle: copy.themeSearchResult,
      resultSummary: (copy, run) =>
          copy.choiceCorrectCount(run.foundTotal, run.totalWords),
      tierDescription: (index) {
        final tier = ThemeSearchTier.values[index];
        return switch (tier) {
          ThemeSearchTier.starter => copy.themeSearchScopeStraight(
            tier.rounds,
            tier.side,
          ),
          ThemeSearchTier.standard => copy.themeSearchScopeDiagonal(
            tier.rounds,
            tier.side,
          ),
          ThemeSearchTier.advanced => copy.themeSearchScopeAny(
            tier.rounds,
            tier.side,
          ),
        };
      },
      practice: () => ThemeSearchRun(ThemeSearchDeck.practice(language)),
      playRound: _play,
      actions: (
        active: store.activeThemeSearch,
        latest: store.latestThemeSearch,
        start: (seed, tier) => store.startThemeSearch(
          seed: seed,
          tier: ThemeSearchTier.values[tier],
          language: language,
        ),
        save: (session, action, elapsed) =>
            store.saveThemeSearch(session, action, activeMs: elapsed),
        saveTime: store.saveThemeSearchTime,
        discard: store.discardThemeSearch,
      ),
    );
  }
}

PlayRound _play(
  BuildContext context,
  ThemeSearchRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final board = run.board;
  final n = board.side;
  final theme = copy.themeSearchTheme(board.theme);
  return machineRound(
    context,
    run: run,
    act: act,
    prompt: theme,
    solved: theme,
    failed: theme,
    note: copy.languageContentReview,
    help: switch (run.lastFind) {
      null => run.anchor == null ? copy.themeSearchHint : copy.themeSearchEnd,
      true => copy.wordGridAccepted,
      false => copy.themeSearchMiss,
    },
    helpLines: 1,
    quiet: [(copy.wordGridFinish, ThemeSearchRun.finishAction)],
    minBoard:
        n *
            (n <= 5
                ? 49
                : n <= 7
                ? 40
                : 37) +
        WordShelf.height +
        42,
    under: WordShelf(
      words: [
        for (final (i, word) in board.words.indexed)
          (
            text: word.shown,
            found: run.found.contains(i)
                ? true
                : run.reviewing
                ? false
                : null,
            color: run.found.contains(i) ? PlayTone.letter(i) : null,
          ),
      ],
    ),
    board: (send, press) => LetterBoard.ends(
      side: n,
      letters: board.letters,
      boardLabel: copy.wordGridBoard(n),
      label: (cell) => copy.wordGridCell(
        cell ~/ n + 1,
        cell % n + 1,
        board.letters[cell].toUpperCase(),
      ),
      picked: [?run.anchor],
      lines: [
        for (final (i, word) in board.words.indexed)
          if (run.found.contains(i) || run.reviewing)
            (
              cells: word.cells,
              color: PlayTone.letter(i),
              open: !run.found.contains(i),
            ),
      ],
      onCell: run.reviewing
          ? null
          : (cell) => send(ThemeSearchRun.cellAction(cell)),
    ),
  );
}
