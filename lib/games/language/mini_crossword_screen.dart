import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/buffered_round_input.dart';
import '../framework/play/play.dart';
import '../framework/choice_training_screen.dart';
import 'mini_crossword_rules.dart';
import 'word_answer_round.dart';
import 'mini_crossword_session.dart';
import 'language_choice.dart';

class MiniCrosswordScreen extends StatelessWidget {
  const MiniCrosswordScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final MiniCrosswordStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final language = languageForLocale(
      Localizations.localeOf(context),
      MiniCrosswordDeck.languages,
    );
    return ChoiceTrainingScreen<
      MiniCrosswordRun,
      MiniCrosswordSession,
      MiniCrosswordConflict
    >(
      initialSeed: initialSeed,
      title: copy.miniCrosswordTitle,
      introduction: copy.miniCrosswordIntro,
      resultTitle: copy.miniCrosswordResult,
      resultSummary: (copy, run) =>
          copy.choiceCorrectCount(run.wordsRight, run.totalWords),
      tierDescription: (index) {
        final tier = MiniCrosswordTier.values[index];
        return copy.miniCrosswordScope(tier.rounds, tier.words);
      },
      practice: () => MiniCrosswordRun(MiniCrosswordDeck.practice(language)),
      setupExtra: contentReviewNote,
      playRound: _play,
      actions: (
        active: store.activeMiniCrossword,
        latest: store.latestMiniCrossword,
        start: (seed, tier) => store.startMiniCrossword(
          seed: seed,
          tier: MiniCrosswordTier.values[tier],
          language: language,
        ),
        save: (session, action, elapsed) =>
            store.saveMiniCrossword(session, action, activeMs: elapsed),
        saveTime: store.saveMiniCrosswordTime,
        discard: store.discardMiniCrossword,
      ),
    );
  }
}

String _clueText(AppLocalizations copy, CrosswordClue clue) =>
    switch (clue.kind) {
      ClueKind.same => copy.miniCrosswordSame(clue.hint),
      ClueKind.opposite => copy.miniCrosswordOpposite(clue.hint),
    };

PlayRound _play(
  BuildContext context,
  MiniCrosswordRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final puzzle = run.puzzle;
  final review = run.reviewing;
  String clue(int i) => copy.miniCrosswordClue(
    i + 1,
    puzzle.entries[i].letters.length,
    _clueText(copy, puzzle.entries[i].clue),
  );
  String way(int i) => puzzle.entries[i].across
      ? copy.miniCrosswordAcross
      : copy.miniCrosswordDown;
  final brief = PlayAsk.tight(context);
  final verdict = run.correct
      ? copy.miniCrosswordSolved
      : copy.miniCrosswordChecked;
  final width = math.min(MediaQuery.sizeOf(context).width, 620) - 32.0;
  final beside = PlayFrame.sideways(context);
  final letters = PlayPad.wrap(
    [
      for (final letter in run.keyboard)
        PadKey(
          text: letter.toUpperCase(),
          label: copy.wordGuessKey(letter.toUpperCase()),
          onTap: act != null && run.canApply(letter) ? () => act(letter) : null,
        ),
    ],
    beside ? MediaQuery.sizeOf(context).width * .26 : width,
    gap: 4,
    least: 32,
  );
  final padHeight = 60 + letters.length * (letters.length > 5 ? 42.0 : 52.0);
  final scale = MediaQuery.textScalerOf(context).scale(1);
  // The clues of the review take as many lines as large text needs.
  var clues = 24.0;
  for (var i = 0; review && i < puzzle.entries.length; i++) {
    clues +=
        6 + 22 * scale * (clue(i).length * 9 * scale / (width - 50)).ceil();
  }
  return PlayRound(
    ask: review
        ? PlayAsk(verdict, brief: brief)
        : PlayAsk(clue(run.selected), note: way(run.selected), brief: brief),
    asks: [
      for (var i = 0; i < puzzle.entries.length; i++)
        PlayAsk(clue(i), note: way(i), brief: brief),
      if (review) PlayAsk(verdict, brief: brief),
    ],
    said: review ? verdict : null,
    hold: 1500,
    minBoard:
        // A clue key also reaches each word, so the squares may be smaller.
        PlayCells.least(puzzle.rows) * (puzzle.rows > 7 ? .86 : 1) +
        (review ? clues : padHeight + 12),
    action: Row(
      spacing: 10,
      children: [
        Expanded(
          child: FilledButton(
            onPressed: act != null && run.canApply(MiniCrosswordRun.checkAction)
                ? () => act(MiniCrosswordRun.checkAction)
                : null,
            child: Text(copy.miniCrosswordCheck, textAlign: TextAlign.center),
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
                  onTap:
                      act != null && run.canApply(MiniCrosswordRun.deleteAction)
                      ? () => act(MiniCrosswordRun.deleteAction)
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
      builder: (context, queue) => Focus(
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
          final letter = event.character?.toLowerCase();
          final action = key == LogicalKeyboardKey.backspace
              ? MiniCrosswordRun.deleteAction
              : enter
              ? MiniCrosswordRun.checkAction
              : run.keyboard.contains(letter)
              ? letter
              // The clues count from 1, their actions from 0.
              : switch (int.tryParse(letter ?? '')) {
                  final n? when n > 0 => '${n - 1}',
                  _ => null,
                };
          if (action == null) return KeyEventResult.ignored;
          queue(action);
          return KeyEventResult.handled;
        },
        child: review
            ? Column(
                spacing: 12,
                children: [
                  Expanded(child: _Grid(run: run, onTap: null)),
                  PlayLines(
                    [for (var i = 0; i < puzzle.entries.length; i++) clue(i)],
                    labels: [
                      for (final (i, entry) in puzzle.entries.indexed)
                        '${run.entryRight(entry) ? copy.languageChoiceCorrect : copy.languageChoiceIncorrect} '
                            '${clue(i)}',
                    ],
                    marks: [
                      for (final entry in puzzle.entries) run.entryRight(entry),
                    ],
                  ),
                ],
              )
            : BoardAndPad(
                board: _Grid(run: run, onTap: queue),
                padHeight: padHeight,
                pad: (beside) => Column(
                  spacing: 10,
                  children: [
                    SizedBox(
                      height: 50,
                      child: PlayPad(
                        most: 420,
                        rows: [
                          [
                            for (var i = 0; i < puzzle.entries.length; i++)
                              PadKey(
                                label: '${clue(i)}, ${way(i)}',
                                selected: i == run.selected,
                                face: i == run.selected ? PlayTone.lit : null,
                                onTap: () => queue('$i'),
                                child: (ink) => _ClueMark(
                                  i + 1,
                                  puzzle.entries[i].across,
                                  ink,
                                ),
                              ),
                          ],
                        ],
                      ),
                    ),
                    Expanded(
                      child: PlayPad(
                        rows: letters,
                        gap: 4,
                        size: 24,
                        face: PlayTone.plain,
                        direction: Directionality.of(context),
                      ),
                    ),
                  ],
                ),
              ),
      ),
    ),
  );
}

/// The number of a clue and which way its word runs.
class _ClueMark extends StatelessWidget {
  const _ClueMark(this.number, this.across, this.ink);

  final int number;
  final bool across;
  final Color ink;

  @override
  Widget build(BuildContext context) => FittedBox(
    fit: BoxFit.scaleDown,
    child: MediaQuery.withNoTextScaling(
      child: Row(
        children: [
          Text(
            '$number',
            style: playText(context, 24, display: true, color: ink),
          ),
          Icon(
            // Mirrors by itself where words run from the right.
            across ? Icons.arrow_forward_rounded : Icons.arrow_downward_rounded,
            size: 18,
            color: ink,
          ),
        ],
      ),
    ),
  );
}

class _Grid extends StatelessWidget {
  const _Grid({required this.run, required this.onTap});

  final MiniCrosswordRun run;
  final ValueChanged<String>? onTap;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final puzzle = run.puzzle;
    final review = run.reviewing;
    final active = run.entry.cells;
    // Words of right-to-left languages start on the right.
    final rtl = Directionality.of(context) == TextDirection.rtl;
    (int, int) at(int i) {
      final c = i % puzzle.cols;
      return (i ~/ puzzle.cols, rtl ? puzzle.cols - 1 - c : c);
    }

    int index((int, int) cell) =>
        cell.$1 * puzzle.cols + (rtl ? puzzle.cols - 1 - cell.$2 : cell.$2);
    final numbers = <(int, int), int>{
      for (final (i, e) in puzzle.entries.indexed) (e.row, e.col): i + 1,
    };
    final next = active.where((c) => !run.fills.containsKey(c)).firstOrNull;
    return PlayCells(
      rows: puzzle.rows,
      columns: puzzle.cols,
      most: 62,
      boardLabel: copy.miniCrosswordGrid(puzzle.rows, puzzle.cols),
      selected: review || next == null ? null : index(next),
      solved: run.correct,
      verdict: review && !run.correct
          ? (i) => puzzle.solution.containsKey(at(i))
                ? run.fills[at(i)] == puzzle.solution[at(i)]
                : null
          : null,
      enabled: (i) => puzzle.solution.containsKey(at(i)),
      // A cell chooses its word; where two cross, the other one.
      onTap: onTap == null
          ? null
          : (i) {
              final words = [
                for (final (k, e) in puzzle.entries.indexed)
                  if (e.cells.contains(at(i))) k,
              ];
              final now = words.indexOf(run.selected);
              final to = words[(now + 1) % words.length];
              if (to != run.selected) onTap!('$to');
            },
      label: (i) {
        final letter = review ? puzzle.solution[at(i)] : run.fills[at(i)];
        return [
          if (numbers[at(i)] case final n?) '$n',
          letter?.toUpperCase() ?? copy.mathMatrixBlank,
        ].join(', ');
      },
      cell: (i) {
        final cell = at(i);
        if (!puzzle.solution.containsKey(cell)) return const PlayCell.bare();
        final letter = review ? puzzle.solution[cell]! : run.fills[cell];
        final number = numbers[cell];
        return PlayCell(
          face: !review && active.contains(cell)
              ? const Color(0xffffdf9e)
              : PlayTone.plain,
          value: letter,
          content: (ink) => Stack(
            fit: StackFit.expand,
            children: [
              if (letter != null) CellText(letter.toUpperCase(), ink),
              if (number != null)
                PositionedDirectional(
                  start: 4,
                  top: 1,
                  child: MediaQuery.withNoTextScaling(
                    child: Text(
                      '$number',
                      style: playText(context, 12, color: ink),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
