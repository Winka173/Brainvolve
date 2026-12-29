import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/buffered_round_input.dart';
import '../framework/play/play.dart';
import '../framework/choice_training_screen.dart';
import 'code_breaker_rules.dart';
import 'code_breaker_session.dart';

class CodeBreakerScreen extends StatelessWidget {
  const CodeBreakerScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final CodeBreakerStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      CodeBreakerRun,
      CodeBreakerSession,
      CodeBreakerConflict
    >(
      initialSeed: initialSeed,
      title: copy.codeBreakerTitle,
      introduction: copy.codeBreakerIntro,
      resultTitle: copy.codeBreakerResult,
      resultSummary: (copy, run) =>
          copy.codeBreakerUsed(run.guesses.length, run.puzzle.tier.attempts),
      tierDescription: (index) {
        final tier = CodeBreakerTier.values[index];
        return copy.codeBreakerScope(tier.length, tier.alphabet, tier.attempts);
      },
      practice: () => CodeBreakerRun(const CodeBreakerDeck.practice()),
      playRound: _play,
      showRoundProgress: false,
      actions: (
        active: store.activeCodeBreaker,
        latest: store.latestCodeBreaker,
        start: (seed, tier) => store.startCodeBreaker(
          seed: seed,
          tier: CodeBreakerTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveCodeBreaker(session, action, activeMs: elapsed),
        saveTime: store.saveCodeBreakerTime,
        discard: store.discardCodeBreaker,
      ),
    );
  }
}

PlayRound _play(
  BuildContext context,
  CodeBreakerRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);

  final tier = run.puzzle.tier;
  final draft = run.draft;
  final review = run.reviewing;
  final left = tier.attempts - run.guesses.length;
  final brief = PlayAsk.tight(context);
  final twice =
      draft.length == tier.length && !run.canApply(CodeBreakerRun.submitAction);
  PlayAsk ask(String note) => PlayAsk(
    copy.codeBreakerPrompt,
    note: note,
    line: copy.codeBreakerRemaining(left),
    brief: brief,
  );
  final rule = tier.repeats ? copy.codeBreakerRepeats : copy.codeBreakerUnique;
  final over = PlayAsk(
    run.solved ? copy.codeBreakerSolved : copy.codeBreakerFailed,
    note: copy.codeBreakerRevealed(_codeText(run.puzzle.secret)),
    line: copy.codeBreakerUsed(run.guesses.length, tier.attempts),
    brief: brief,
  );
  final keys = tier.alphabet;
  return PlayRound(
    ask: review ? over : ask(twice ? copy.codeBreakerDuplicate : rule),
    asks: [ask(rule), ask(copy.codeBreakerDuplicate), if (review) over],
    said: review ? over.title : null,
    // The clues are worth another look once the code is known.
    auto: false,
    figure: '${run.guesses.length}/${tier.attempts}',
    figureLabel: copy.codeBreakerUsed(run.guesses.length, tier.attempts),
    progress: run.guesses.length / tier.attempts,
    minBoard: review ? 220 : 330,
    action: Row(
      spacing: 10,
      children: [
        Expanded(
          child: FilledButton(
            onPressed: act != null && run.canApply(CodeBreakerRun.submitAction)
                ? () => act(CodeBreakerRun.submitAction)
                : null,
            child: Text(copy.codeBreakerSubmit, textAlign: TextAlign.center),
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
                  label: copy.codeBreakerUndo,
                  face: PlayTone.plain,
                  onTap: act != null && run.canApply(CodeBreakerRun.undoAction)
                      ? () => act(CodeBreakerRun.undoAction)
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
        final log = _ClueLog(run);
        if (review) return log;
        return BoardAndPad(
          board: log,
          padHeight: 138,
          pad: (beside) => Column(
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: 14,
            children: [
              Semantics(
                container: true,
                liveRegion: true,
                label: draft.isEmpty
                    ? copy.codeBreakerEmptyDraft
                    : copy.codeBreakerDraft(_codeText(draft)),
                excludeSemantics: true,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  spacing: 7,
                  children: [
                    for (var i = 0; i < tier.length; i++)
                      Flexible(
                        child: SizedBox(
                          width: 58,
                          height: 62,
                          child: i < draft.length
                              ? PlayPiece(
                                  key: ValueKey((i, draft[i])),
                                  face: _face(draft[i]),
                                  content: (look, ink) => PieceText(
                                    draft[i].toUpperCase(),
                                    color: ink,
                                    size: 34,
                                  ),
                                )
                              : const PlayWell(radius: 14),
                        ),
                      ),
                  ],
                ),
              ),
              SizedBox(
                height: 60,
                child: PlayPad(
                  most: 480,
                  rows: [
                    [
                      for (var i = 0; i < keys; i++)
                        PadKey(
                          text: String.fromCharCode(65 + i),
                          label: copy.codeBreakerAdd(
                            String.fromCharCode(65 + i),
                          ),
                          face: _face(String.fromCharCode(97 + i)),
                          onTap: run.canApply(String.fromCharCode(97 + i))
                              ? () => queue(String.fromCharCode(97 + i))
                              : null,
                        ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        );
      },
    ),
  );
}

/// Every letter keeps one colour in the keys, the draft and the clues.
Color _face(String letter) => PlayTone.letter(letter.codeUnitAt(0) - 97);

/// The opening clues and the guesses so far, the newest at the bottom.
class _ClueLog extends StatelessWidget {
  const _ClueLog(this.run);

  final CodeBreakerRun run;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final rows = [
      for (final (i, clue) in run.puzzle.clues.indexed)
        _ClueRow(clue, copy.codeBreakerOpening(i + 1)),
      for (final (i, guess) in run.guesses.indexed)
        _ClueRow(guess, copy.codeBreakerGuess(i + 1)),
    ];
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      spacing: 12,
      children: [
        Flexible(
          child: SingleChildScrollView(
            reverse: true,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: Column(spacing: 8, children: rows),
              ),
            ),
          ),
        ),
        // What the two marks mean.
        Text(
          copy.codeBreakerHint,
          textAlign: TextAlign.center,
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
          style: playText(context, 14, weight: FontWeight.w700),
        ),
      ],
    );
  }
}

/// One code and what is right about it: a full mark for each letter in its
/// place, a ring for each one that belongs elsewhere.
class _ClueRow extends StatelessWidget {
  const _ClueRow(this.clue, this.label);

  final CodeClue clue;
  final String label;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final tone = PlayTheme.of(context);
    final exact = copy.codeBreakerExact(clue.feedback.exact);
    final misplaced = copy.codeBreakerMisplaced(clue.feedback.misplaced);
    return Semantics(
      container: true,
      label:
          '${copy.codeBreakerClueCode(label, _codeText(clue.code))}. '
          '$exact. $misplaced',
      excludeSemantics: true,
      child: PlayWell(
        radius: 14,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 10, 8),
          child: MediaQuery.withClampedTextScaling(
            maxScaleFactor: 1.3,
            child: Row(
              children: [
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 76),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(label, style: playText(context, 15)),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  flex: 2,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(
                      textDirection: TextDirection.ltr,
                      spacing: 4,
                      children: [
                        for (final letter in clue.code.split(''))
                          DecoratedBox(
                            decoration: BoxDecoration(
                              color: _face(letter),
                              borderRadius: BorderRadius.circular(8),
                              border: tone.outline == null
                                  ? null
                                  : Border.all(color: tone.outline!),
                            ),
                            child: SizedBox.square(
                              dimension: 38,
                              child: Center(
                                child: Text(
                                  letter.toUpperCase(),
                                  style: playText(
                                    context,
                                    20,
                                    display: true,
                                    color: PlayTone.onFace,
                                    height: 1.1,
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(
                      children: [
                        for (final (icon, count) in [
                          (Icons.check_circle_rounded, clue.feedback.exact),
                          (Icons.circle_outlined, clue.feedback.misplaced),
                        ]) ...[
                          Icon(icon, size: 22, color: tone.ink),
                          SizedBox(
                            width: 24,
                            child: Text(
                              ' $count',
                              style: playText(
                                context,
                                20,
                                display: true,
                                height: 1.1,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

String _codeText(String code) => code.toUpperCase().split('').join(' ');
