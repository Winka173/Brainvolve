import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/buffered_round_input.dart';
import '../framework/play/play.dart';
import '../framework/choice_training_screen.dart';
import 'word_builder_rules.dart';
import 'word_guess_rules.dart';
import 'word_guess_session.dart';
import 'language_choice.dart';

class WordGuessScreen extends StatelessWidget {
  const WordGuessScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final WordGuessStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final language = languageForLocale(
      Localizations.localeOf(context),
      WordBoard.languages,
    );
    return ChoiceTrainingScreen<
      WordGuessRun,
      WordGuessSession,
      WordGuessConflict
    >(
      initialSeed: initialSeed,
      title: copy.wordGuessTitle,
      introduction: copy.wordGuessIntro,
      resultTitle: copy.wordGuessResult,
      resultSummary: (copy, run) => copy.wordGuessResultSummary(
        run.results.whereType<int>().length,
        run.roundCount,
      ),
      tierDescription: (index) {
        final tier = WordGuessTier.values[index];
        return copy.wordGuessScope(
          tier.rounds,
          tier.length(language),
          tier.guesses,
        );
      },
      practice: () => WordGuessRun(WordGuessDeck.practice(language), 6),
      playRound: _play,
      actions: (
        active: store.activeWordGuess,
        latest: store.latestWordGuess,
        start: (seed, tier) => store.startWordGuess(
          seed: seed,
          tier: WordGuessTier.values[tier],
          language: language,
        ),
        save: (session, action, elapsed) =>
            store.saveWordGuess(session, action, activeMs: elapsed),
        saveTime: store.saveWordGuessTime,
        discard: store.discardWordGuess,
      ),
    );
  }
}

const _amber = Color(0xffffc53d);
const _absent = Color(0xffb9ae95);

PlayRound _play(
  BuildContext context,
  WordGuessRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);

  final review = run.reviewing;
  final rows = run.rows;
  final said = !review
      ? null
      : run.solved
      ? copy.wordGuessSolved(rows.length)
      : copy.wordGuessMissed(run.answer.toUpperCase());
  final ask = PlayAsk(
    copy.wordGuessGuesses(
      math.min(rows.length + (review ? 0 : 1), run.guesses),
      run.guesses,
    ),
  );
  final width = math.min(MediaQuery.sizeOf(context).width, 620) - 32.0;
  final across = PlayFrame.sideways(context)
      ? MediaQuery.sizeOf(context).width * .26
      : width;
  final letters = PlayPad.wrap(
    [
      for (final letter in run.deck.keyboard)
        PadKey(
          text: letter.toUpperCase(),
          label: copy.wordGuessKey(letter.toUpperCase()),
          look: run.keyMarks[letter] == LetterMark.correct
              ? PieceLook.right
              : PieceLook.idle,
          face: switch (run.keyMarks[letter]) {
            LetterMark.present => _amber,
            LetterMark.absent => _absent,
            _ => null,
          },
          onTap: act != null && run.canApply(letter) ? () => act(letter) : null,
        ),
    ],
    across,
    gap: 4,
    least: 32,
  );
  final many = letters.length > 5;
  final padHeight =
      letters.length *
      (letters.length > 8
          ? 38.0
          : many
          ? 42.0
          : 52.0);
  return PlayRound(
    ask: review && !run.solved ? PlayAsk(said!) : ask,
    asks: [
      ask,
      if (review) PlayAsk(copy.wordGuessMissed(run.answer.toUpperCase())),
    ],
    said: said,
    // After the last word there is something to share.
    auto: !run.complete,
    hold: 1500,
    minBoard: PlayCells.least(run.guesses) + (review ? 60 : padHeight + 12),
    action: Row(
      spacing: 10,
      children: [
        Expanded(
          child: FilledButton(
            onPressed: act != null && run.canApply(WordGuessRun.submitAction)
                ? () => act(WordGuessRun.submitAction)
                : null,
            child: Text(copy.wordGuessEnter, textAlign: TextAlign.center),
          ),
        ),
        SizedBox(
          width: 72,
          height: 54,
          child: PlayPad(
            rows: [
              [
                PadKey(
                  icon: Icons.backspace_rounded,
                  label: copy.wordGuessDelete,
                  face: PlayTone.plain,
                  onTap: act != null && run.canApply(WordGuessRun.deleteAction)
                      ? () => act(WordGuessRun.deleteAction)
                      : null,
                ),
              ],
            ],
          ),
        ),
      ],
    ),
    board: BufferedRoundInput(
      run: run,
      send: act,
      builder: (context, queue) {
        final grid = _Guesses(run);
        return Focus(
          key: ValueKey(run.round),
          autofocus: true,
          includeSemantics: false,
          onKeyEvent: (node, event) {
            if (review || event is KeyUpEvent) return KeyEventResult.ignored;
            final key = event.logicalKey;
            final enter =
                key == LogicalKeyboardKey.enter ||
                key == LogicalKeyboardKey.numpadEnter;
            if (enter && !node.hasPrimaryFocus) return KeyEventResult.ignored;
            final action = key == LogicalKeyboardKey.backspace
                ? WordGuessRun.deleteAction
                : enter
                ? WordGuessRun.submitAction
                : event.character?.toLowerCase();
            if (action == null ||
                key != LogicalKeyboardKey.backspace &&
                    !enter &&
                    !run.deck.keyboard.contains(action)) {
              return KeyEventResult.ignored;
            }
            queue(action);
            return KeyEventResult.handled;
          },
          child: review
              ? Column(
                  spacing: 12,
                  children: [
                    Expanded(child: grid),
                    // A spoiler-free grid of colours to share, like the daily
                    // word games.
                    if (run.complete)
                      TextButton.icon(
                        onPressed: () => SharePlus.instance.share(
                          ShareParams(text: wordGuessShareText(copy, run)),
                        ),
                        icon: const Icon(Icons.ios_share_rounded),
                        label: Text(copy.wordGuessShare),
                      ),
                  ],
                )
              : BoardAndPad(
                  board: grid,
                  padHeight: padHeight,
                  pad: (beside) => PlayPad(
                    rows: letters,
                    gap: 4,
                    size: 24,
                    face: PlayTone.plain,
                    direction: Directionality.of(context),
                  ),
                ),
        );
      },
    ),
  );
}

/// The guesses so far. A checked letter says by its height, its colour and
/// its corner whether it is in place, elsewhere or not in the word.
class _Guesses extends StatelessWidget {
  const _Guesses(this.run);

  final WordGuessRun run;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final length = run.deck.length;
    final rows = run.rows;
    final marks = [for (final row in rows) markGuess(row, run.answerLetters)];
    final typing = run.reviewing ? const <String>[] : run.typing;
    String? letter(int r, int c) {
      final row = r < rows.length
          ? rows[r]
          : r == rows.length
          ? typing
          : const <String>[];
      return c < row.length ? row[c].toUpperCase() : null;
    }

    final said = run.reviewing || typing.isEmpty
        ? null
        : copy.wordGuessTyping(typing.join().toUpperCase());
    // Words of right-to-left languages are written that way.
    final rtl = Directionality.of(context) == TextDirection.rtl;
    int column(int i) => rtl ? length - 1 - i % length : i % length;
    return Semantics(
      container: true,
      explicitChildNodes: true,
      liveRegion: true,
      label: said ?? copy.wordGuessEmpty,
      child: PlayCells(
        rows: run.guesses,
        columns: length,
        most: 66,
        onTap: null,
        label: (i) {
          final r = i ~/ length, text = letter(r, column(i));
          if (text == null) return '';
          if (r >= rows.length) return text;
          return switch (marks[r][column(i)]) {
            LetterMark.correct => copy.wordGuessCorrectLetter(text),
            LetterMark.present => copy.wordGuessPresentLetter(text),
            LetterMark.absent => copy.wordGuessAbsentLetter(text),
          };
        },
        cell: (i) {
          final r = i ~/ length, text = letter(r, column(i));
          final mark = r < rows.length ? marks[r][column(i)] : null;
          if (text == null) {
            return const PlayCell(face: PlayCell.fixed, sunk: true);
          }
          return PlayCell(
            face: switch (mark) {
              LetterMark.correct => PlayTone.right,
              LetterMark.present => _amber,
              LetterMark.absent => _absent,
              null => PlayTone.plain,
            },
            ink: mark == LetterMark.correct
                ? PlayTone.onVerdict
                : PlayTone.onFace,
            sunk: mark == LetterMark.absent,
            value: (text, mark),
            content: (ink) => Stack(
              fit: StackFit.expand,
              children: [
                CellText(text, ink),
                if (mark == LetterMark.correct)
                  Align(
                    alignment: AlignmentDirectional.topEnd,
                    child: Padding(
                      padding: const EdgeInsets.all(2),
                      child: VerdictMark(true, 1, ink, 13),
                    ),
                  )
                else if (mark == LetterMark.present)
                  Align(
                    alignment: AlignmentDirectional.topEnd,
                    child: Padding(
                      padding: const EdgeInsets.all(2),
                      child: Icon(
                        Icons.swap_horiz_rounded,
                        color: ink,
                        size: 15,
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// Coloured squares for each guess of the last word, without letters.
String wordGuessShareText(AppLocalizations copy, WordGuessRun run) {
  final rows = [
    for (final row in run.rows)
      markGuess(row, run.answerLetters)
          .map(
            (m) => switch (m) {
              LetterMark.correct => '\u{1F7E9}',
              LetterMark.present => '\u{1F7E8}',
              LetterMark.absent => '\u{2B1C}',
            },
          )
          .join(),
  ];
  final score = run.solved
      ? '${run.rows.length}/${run.guesses}'
      : 'X/${run.guesses}';
  return '${copy.wordGuessTitle} $score\n${rows.join('\n')}';
}
