import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/buffered_round_input.dart';
import '../framework/choice_training_screen.dart';
import '../framework/play/play.dart';
import 'detective_logic_content.dart';
import 'detective_logic_rules.dart';
import 'detective_logic_session.dart';

class DetectiveLogicScreen extends StatelessWidget {
  const DetectiveLogicScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final DetectiveLogicStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      DetectiveLogicRun,
      DetectiveLogicSession,
      DetectiveLogicConflict
    >(
      initialSeed: initialSeed,
      title: copy.detectiveLogicTitle,
      introduction: copy.detectiveLogicIntro,
      resultTitle: copy.detectiveLogicResult,
      resultSummary: (copy, run) =>
          copy.detectiveLogicCompleted(run.correctSuspects, run.roundCount),
      tierDescription: (index) {
        final tier = DetectiveLogicTier.values[index];
        return copy.detectiveLogicScope(tier.rounds, tier.suspects);
      },
      practice: () => DetectiveLogicRun(DetectiveLogicDeck.practice()),
      playRound: _play,
      actions: (
        active: store.activeDetectiveLogic,
        latest: store.latestDetectiveLogic,
        start: (seed, tier) => store.startDetectiveLogic(
          seed: seed,
          tier: DetectiveLogicTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveDetectiveLogic(session, action, activeMs: elapsed),
        saveTime: store.saveDetectiveLogicTime,
        discard: store.discardDetectiveLogic,
      ),
    );
  }
}

PlayRound _play(
  BuildContext context,
  DetectiveLogicRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final puzzle = run.puzzle;
  final text = caseTextIn(Localizations.localeOf(context).languageCode);
  final people = puzzle.suspects.length;
  final brief = text(puzzle.file.brief);
  // More people need the room; the case is then told behind the book.
  final told = people < 4;
  final ask = PlayAsk(
    text(puzzle.file.title),
    note: copy.detectiveLogicCitePrompt(run.proof.length),
    brief: true,
  );
  final proof = copy.detectiveLogicExampleProof(
    puzzle.minimumProof.length,
    puzzle.minimumProof
        .map((clue) => text(puzzle.evidence(clue).source))
        .join(', '),
  );
  PlayAsk? review;
  if (run.reviewing) {
    review = PlayAsk(
      copy.detectiveLogicVerdict(
        puzzle.person(puzzle.solution),
        run.roundPoints,
      ),
      note: run.supported
          ? copy.detectiveLogicProofSupported
          : copy.detectiveLogicProofWeak(
              puzzle.candidates(run.proof).map(puzzle.person).join(', '),
            ),
      line: proof,
      brief: true,
    );
  }
  final rows = people * (people < 5 ? 82.0 : 66.0);
  return PlayRound(
    ask: review ?? ask,
    asks: [ask, ?review],
    said: review == null
        ? null
        : saidVerdict(
            context,
            run.correct,
            '${review.title}. '
            '${copy.detectiveLogicYourVerdict(puzzle.person(run.suspect!))} '
            '${review.note} $proof',
          ),
    minBoard:
        rows +
        (told ? 150 : 100) *
            MediaQuery.textScalerOf(context).scale(1).clamp(1, 2),
    // Who it was, and the shortest proof, are the point of the round.
    auto: false,
    board: BufferedRoundInput(
      key: ValueKey(run.round),
      run: run,
      send: act,
      builder: (context, queue) => ReadAndAnswer(
        answerHeight: rows,
        read: PlayClues(
          key: ValueKey(run.round),
          [
            for (var clue = 0; clue < puzzle.clues.length; clue++)
              '${text(puzzle.evidence(clue).source)}: '
                  '${text(puzzle.evidence(clue).report)}',
          ],
          said: [
            for (var clue = 0; clue < puzzle.clues.length; clue++)
              '${copy.detectiveLogicEvidenceName(clue + 1, text(puzzle.evidence(clue).source))}. '
                  '${text(puzzle.evidence(clue).report)} '
                  '${_requires(copy, puzzle, clue, text)}',
          ],
          largest: 19,
          head: told ? brief : null,
          picked: run.proof,
          onPick: act == null || run.reviewing
              ? null
              : (clue) => queue(DetectiveLogicRun.cite(clue)),
        ),
        answer: Column(
          spacing: 8,
          children: [
            for (var i = 0; i < people; i++)
              Expanded(
                child: _Person(
                  run: run,
                  index: i,
                  text: text,
                  choose: act == null || run.reviewing
                      ? null
                      : () => queue(DetectiveLogicRun.choose(i)),
                ),
              ),
          ],
        ),
      ),
    ),
    action: Row(
      spacing: 8,
      children: [
        Expanded(
          child: FilledButton(
            onPressed:
                act != null && run.canApply(DetectiveLogicRun.gradeAction)
                ? () => act(DetectiveLogicRun.gradeAction)
                : null,
            child: Text(copy.detectiveLogicCheck, textAlign: TextAlign.center),
          ),
        ),
        Builder(
          builder: (context) => IconButton(
            tooltip: copy.detectiveLogicEvidence,
            constraints: const BoxConstraints(minWidth: 52, minHeight: 52),
            iconSize: 28,
            color: PlayTheme.of(context).action,
            onPressed: () => showPlayNotes(
              context,
              title: text(puzzle.file.title),
              lines: [
                brief,
                puzzle.file.ledger
                    .map((field) => text(field.label))
                    .join(' · '),
                for (var clue = 0; clue < puzzle.clues.length; clue++)
                  '${text(puzzle.evidence(clue).source)}. '
                      '${_requires(copy, puzzle, clue, text)}',
              ],
            ),
            icon: const Icon(Icons.menu_book_rounded),
          ),
        ),
      ],
    ),
  );
}

/// What a piece of evidence asks for, field by field.
String _requires(
  AppLocalizations copy,
  DetectivePuzzle puzzle,
  int clue,
  String Function(CaseText) text,
) {
  final info = puzzle.evidence(clue);
  final facts = info.checks
      .map((check) {
        final field = puzzle.file.ledger[check.field];
        return copy.detectiveLogicFact(
          text(field.label),
          check.values.map((value) => text(field.values[value])).join(' / '),
        );
      })
      .join(' · ');
  return info.checks.length == 1
      ? copy.detectiveLogicOneRule(facts)
      : info.any
      ? copy.detectiveLogicAnyRule(facts)
      : copy.detectiveLogicAllRule(facts);
}

/// One of the people: the name and what is known about them. After the check
/// it says which evidence rules them out.
class _Person extends StatelessWidget {
  const _Person({
    required this.run,
    required this.index,
    required this.text,
    required this.choose,
  });

  final DetectiveLogicRun run;
  final int index;
  final String Function(CaseText) text;
  final VoidCallback? choose;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final puzzle = run.puzzle;
    final notes = puzzle.file.ledger
        .map(
          (field) => copy.detectiveLogicFact(
            text(field.label),
            text(field.values[field.notes[puzzle.suspects[index]]]),
          ),
        )
        .join(' · ');
    // With so many facts the values alone are readable; the book and the
    // spoken label say what each belongs to.
    final facts = puzzle.file.ledger.length > 4
        ? puzzle.file.ledger
              .map(
                (field) =>
                    text(field.values[field.notes[puzzle.suspects[index]]]),
              )
              .join(' · ')
        : notes;
    final guilty = index == puzzle.solution;
    final outcome = guilty
        ? copy.detectiveLogicMatches
        : copy.detectiveLogicExcluded(
            [
              for (var clue = 0; clue < puzzle.clues.length; clue++)
                if (!puzzle.fits(index, clue))
                  text(puzzle.evidence(clue).source),
            ].join(', '),
          );
    final caption =
        '${copy.detectiveLogicDossier(puzzle.person(index))} · $notes';
    final chosen = run.suspect == index;
    return PlayPiece(
      quick: true,
      face: PlayTheme.of(context).faces.first,
      selected: chosen,
      steady: true,
      look: !run.reviewing
          ? (chosen ? PieceLook.lit : PieceLook.idle)
          : guilty
          ? (chosen ? PieceLook.right : PieceLook.answer)
          : chosen
          ? PieceLook.wrong
          : PieceLook.rest,
      label: run.reviewing ? '$caption. $outcome' : caption,
      onTap: choose,
      content: (look, ink) => PieceSeal(
        look: look == PieceLook.lit ? PieceLook.idle : look,
        shrink: false,
        child: Row(
          children: [
            SizedBox(
              width: 84,
              child: PieceText(
                puzzle.person(index),
                color: ink,
                size: 21,
                pad: const EdgeInsetsDirectional.only(
                  start: 12,
                ).resolve(Directionality.of(context)),
                align: TextAlign.start,
              ),
            ),
            Expanded(
              child: PieceText(
                run.reviewing ? outcome : facts,
                color: ink,
                size: 17,
                pad: EdgeInsets.fromLTRB(8, 3, run.reviewing ? 28 : 10, 3),
                align: TextAlign.start,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
