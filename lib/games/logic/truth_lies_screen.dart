import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/buffered_round_input.dart';
import '../framework/choice_training_screen.dart';
import '../framework/play/play.dart';
import 'truth_lies_rules.dart';
import 'truth_lies_session.dart';

class TruthLiesScreen extends StatelessWidget {
  const TruthLiesScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final TruthLiesStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      TruthLiesRun,
      TruthLiesSession,
      TruthLiesConflict
    >(
      initialSeed: initialSeed,
      title: copy.truthLiesTitle,
      introduction: copy.truthLiesIntro,
      resultTitle: copy.truthLiesResult,
      resultSummary: (copy, run) =>
          copy.truthLiesGrade(run.hits, run.opportunities),
      tierDescription: (index) {
        final tier = TruthLiesTier.values[index];
        return copy.truthLiesScope(tier.rounds, tier.speakers);
      },
      practice: () => TruthLiesRun(const TruthLiesDeck.practice()),
      playRound: _play,
      actions: (
        active: store.activeTruthLies,
        latest: store.latestTruthLies,
        start: (seed, tier) =>
            store.startTruthLies(seed: seed, tier: TruthLiesTier.values[tier]),
        save: (session, action, elapsed) =>
            store.saveTruthLies(session, action, activeMs: elapsed),
        saveTime: store.saveTruthLiesTime,
        discard: store.discardTruthLies,
      ),
    );
  }
}

PlayRound _play(
  BuildContext context,
  TruthLiesRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final puzzle = run.puzzle;
  final count = puzzle.speakerCount;
  final kinds = {for (final clause in puzzle.clauses) clause.kind};
  final help = [
    if (kinds.contains(TruthClauseKind.either)) copy.truthLiesOrHelp,
    if (kinds.contains(TruthClauseKind.implication)) copy.truthLiesIfHelp,
  ];
  final ask = PlayAsk(copy.truthLiesPrompt, brief: count > 4);
  final grade = PlayAsk(
    copy.truthLiesGrade(run.reviewing ? run.roundHits : count, count),
    brief: count > 4,
  );
  return PlayRound(
    ask: run.reviewing ? grade : ask,
    asks: [ask, grade],
    said: run.reviewing ? saidVerdict(context, run.correct, grade.title) : null,
    minBoard: count * 78,
    hold: 2200,
    board: BufferedRoundInput(
      run: run,
      send: act,
      builder: (context, queue) => LayoutBuilder(
        builder: (context, box) => Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: 620, maxHeight: count * 150),
            child: Column(
              spacing: count > 4 ? 5 : 12,
              children: [
                for (final (index, clause) in puzzle.clauses.indexed)
                  Expanded(
                    child: _Speaker(
                      index: index,
                      clause: clause,
                      choice: run.answers[index],
                      solution: run.reviewing ? puzzle.solution : null,
                      send: act == null ? null : queue,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    ),
    // Six speakers need the height a second row of buttons would take.
    action: Row(
      spacing: 8,
      children: [
        Expanded(
          child: FilledButton(
            onPressed: act != null && run.canApply(TruthLiesRun.gradeAction)
                ? () => act(TruthLiesRun.gradeAction)
                : null,
            child: Text(copy.truthLiesCheck, textAlign: TextAlign.center),
          ),
        ),
        if (help.isNotEmpty)
          Builder(
            builder: (context) => IconButton(
              tooltip: copy.truthLiesLanguageHelp,
              constraints: const BoxConstraints(minWidth: 52, minHeight: 52),
              iconSize: 28,
              color: PlayTheme.of(context).action,
              onPressed: () => showPlayNotes(
                context,
                title: copy.truthLiesLanguageHelp,
                lines: help,
              ),
              icon: const Icon(Icons.menu_book_rounded),
            ),
          ),
      ],
    ),
  );
}

/// One speaker: a letter, what they say, and the two things they can be.
class _Speaker extends StatelessWidget {
  const _Speaker({
    required this.index,
    required this.clause,
    required this.choice,
    required this.solution,
    required this.send,
  });

  final int index;
  final TruthClause clause;
  final bool? choice;
  final int? solution;
  final ValueChanged<String>? send;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final speaker = _name(index);
    final assignment = solution;
    final honest =
        assignment != null && TruthPuzzle.isTruthful(assignment, index);
    final statement = _statement(copy, clause);
    PieceLook look(bool truthful) => assignment == null
        ? (choice == truthful ? PieceLook.lit : PieceLook.idle)
        : truthful == honest
        ? (choice == truthful ? PieceLook.right : PieceLook.answer)
        : choice == truthful
        ? PieceLook.wrong
        : PieceLook.rest;
    return Row(
      spacing: 10,
      children: [
        ExcludeSemantics(
          child: SizedBox(
            width: 44,
            height: 58,
            child: CellPiece(
              child: PieceText(speaker, color: PlayTone.onFace, size: 26),
            ),
          ),
        ),
        Expanded(
          child: Column(
            spacing: 2,
            children: [
              Expanded(
                child: Semantics(
                  container: true,
                  label:
                      '${copy.truthLiesSpeaker(speaker)}. $statement'
                      '${assignment == null
                          ? ''
                          : clause.evaluate(assignment)
                          ? ' ${copy.truthLiesStatementTrue}'
                          : ' ${copy.truthLiesStatementFalse}'}',
                  excludeSemantics: true,
                  child: PieceText(
                    statement,
                    color: PlayTheme.of(context).ink,
                    size: 21,
                    pad: EdgeInsets.zero,
                    align: TextAlign.start,
                  ),
                ),
              ),
              SizedBox(
                height: 48,
                child: PlayPad(
                  size: 20,
                  direction: Directionality.of(context),
                  face: PlayTheme.of(context).faces.first,
                  rows: [
                    [
                      for (final truthful in [true, false])
                        PadKey(
                          text: _role(copy, truthful),
                          label: copy.truthLiesRoleFor(
                            speaker,
                            _role(copy, truthful),
                          ),
                          look: look(truthful),
                          selected: choice == truthful,
                          onTap: send == null || choice == truthful
                              ? null
                              : () =>
                                    send!(TruthLiesRun.label(index, truthful)),
                        ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

String _role(AppLocalizations copy, bool truthful) =>
    truthful ? copy.truthLiesHonest : copy.truthLiesLiar;

String _name(int index) => String.fromCharCode(65 + index);

String _statement(AppLocalizations copy, TruthClause clause) {
  final a = _name(clause.first);
  final b = clause.second == null ? '' : _name(clause.second!);
  return switch (clause.kind) {
    TruthClauseKind.truthful => copy.truthLiesSaysTruthful(a),
    TruthClauseKind.liar => copy.truthLiesSaysLiar(a),
    TruthClauseKind.both => copy.truthLiesSaysBoth(a, b),
    TruthClauseKind.either => copy.truthLiesSaysEither(a, b),
    TruthClauseKind.exactlyOne => copy.truthLiesSaysOne(a, b),
    TruthClauseKind.neither => copy.truthLiesSaysNeither(a, b),
    TruthClauseKind.implication => copy.truthLiesSaysIf(a, b),
  };
}
