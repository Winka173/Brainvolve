import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import '../framework/play/play.dart';
import '../problem_solving/machine_round.dart';
import 'letter_board.dart';
import 'word_grid_rules.dart';
import 'word_grid_session.dart';
import 'language_choice.dart';

class WordGridScreen extends StatelessWidget {
  const WordGridScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final WordGridStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final language = languageForLocale(
      Localizations.localeOf(context),
      WordGridDeck.languages,
    );
    return ChoiceTrainingScreen<WordGridRun, WordGridSession, WordGridConflict>(
      initialSeed: initialSeed,
      title: copy.wordGridTitle,
      introduction: copy.wordGridIntro,
      resultTitle: copy.wordGridResult,
      resultSummary: (copy, run) => copy.wordGridResultSummary(run.foundTotal),
      tierDescription: (index) {
        final tier = WordGridTier.values[index];
        return copy.wordGridScope(
          tier.rounds,
          tier.side,
          tier.goal,
          tier.minimum(language),
        );
      },
      practice: () =>
          WordGridRun(WordGridDeck.practice(language), WordGridTier.starter),
      playRound: _play,
      actions: (
        active: store.activeWordGrid,
        latest: store.latestWordGrid,
        start: (seed, tier) => store.startWordGrid(
          seed: seed,
          tier: WordGridTier.values[tier],
          language: language,
        ),
        save: (session, action, elapsed) =>
            store.saveWordGrid(session, action, activeMs: elapsed),
        saveTime: store.saveWordGridTime,
        discard: store.discardWordGrid,
      ),
    );
  }
}

PlayRound _play(
  BuildContext context,
  WordGridRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final board = run.board;
  final pending = run.pending;
  final found = run.found.toList()..sort();
  final minimum = run.tier.minimum(run.deck.language);
  final feedback = switch (run.lastTrace) {
    null => copy.wordGridEmpty,
    WordGridTrace.accepted => copy.wordGridAccepted,
    WordGridTrace.tooShort => copy.wordGridTooShort(minimum),
    WordGridTrace.repeated => copy.wordGridRepeated,
    WordGridTrace.unknown => copy.wordGridUnknown,
    WordGridTrace.invalid => copy.wordGridInvalid,
  };
  final count = copy.wordGridFound(found.length, run.tier.goal);
  final slots = math.max(run.tier.goal, found.length);
  return machineRound(
    context,
    run: run,
    act: act,
    prompt: count,
    solved: count,
    failed: count,
    note: run.reviewing
        ? copy.wordGridMissed(
            (board.words.difference(run.found).toList()..sort())
                .take(8)
                .map((w) => w.toUpperCase())
                .join(' · '),
          )
        : copy.wordGridHidden(board.words.length, minimum),
    noteLines: 2,
    help: pending.isEmpty
        ? feedback
        : copy.wordGridTrace(
            pending.map((i) => board.letters[i]).join().toUpperCase(),
          ),
    helpLines: 1,
    // The other words are there to be read.
    auto: false,
    check: (copy.wordGridCheck, WordGridRun.submitAction),
    quiet: [
      (copy.wordGridClear, WordGridRun.clearAction),
      (copy.wordGridFinish, WordGridRun.finishAction),
    ],
    minBoard: board.side * 45 + WordShelf.height + 30,
    under: WordShelf(
      label: found.isEmpty
          ? null
          : copy.wordGridList(found.map((w) => w.toUpperCase()).join(' · ')),
      graded: run.reviewing,
      words: [
        for (var i = 0; i < slots; i++)
          i < found.length
              ? (text: found[i], found: true, color: PlayTone.pop)
              : (text: null, found: null, color: null),
      ],
    ),
    board: (send, press) => LetterBoard.trace(
      side: board.side,
      letters: board.letters,
      face: PlayTheme.of(context).face(run.round),
      boardLabel: copy.wordGridBoard(board.side),
      label: (cell) => copy.wordGridCell(
        cell ~/ board.side + 1,
        cell % board.side + 1,
        board.letters[cell].toUpperCase(),
      ),
      picked: pending,
      lines: [
        if (pending.length > 1)
          (cells: pending, color: PlayTone.edge(PlayTone.lit), open: false),
      ],
      onCell: run.reviewing
          ? null
          : (cell) => send(WordGridRun.cellAction(cell)),
      onLift: () => send(WordGridRun.submitAction),
    ),
  );
}
