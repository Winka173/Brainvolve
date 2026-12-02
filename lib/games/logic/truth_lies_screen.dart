import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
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
      buildBoard: _board,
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

List<Widget> _board(
  BuildContext context,
  TruthLiesRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final puzzle = run.puzzle;
  final choices = run.answers;
  return [
    ChoiceHeading(
      run.reviewing
          ? copy.truthLiesGrade(run.roundHits, puzzle.speakerCount)
          : copy.truthLiesPrompt,
    ),
    const SizedBox(height: 8),
    Text(
      run.reviewing
          ? copy.truthLiesReviewHelp
          : copy.truthLiesProgress(choices.length, puzzle.speakerCount),
    ),
    if (!run.reviewing &&
        puzzle.clauses.any(
          (clause) =>
              clause.kind == TruthClauseKind.implication ||
              clause.kind == TruthClauseKind.either,
        ))
      ExpansionTile(
        tilePadding: EdgeInsets.zero,
        title: Text(copy.truthLiesLanguageHelp),
        childrenPadding: const EdgeInsets.only(bottom: 12),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (puzzle.clauses.any(
            (clause) => clause.kind == TruthClauseKind.either,
          ))
            Text(copy.truthLiesOrHelp),
          if (puzzle.clauses.any(
            (clause) => clause.kind == TruthClauseKind.implication,
          )) ...[
            const SizedBox(height: 6),
            Text(copy.truthLiesIfHelp),
          ],
        ],
      ),
    const SizedBox(height: 10),
    for (final (index, clause) in puzzle.clauses.indexed)
      _SpeakerCard(
        index: index,
        clause: clause,
        choice: choices[index],
        solution: run.reviewing ? puzzle.solution : null,
        act: act,
      ),
    if (!run.reviewing) ...[
      const SizedBox(height: 10),
      FilledButton(
        onPressed: act != null && run.canApply(TruthLiesRun.gradeAction)
            ? () => act(TruthLiesRun.gradeAction)
            : null,
        child: Text(copy.truthLiesCheck),
      ),
    ],
  ];
}

class _SpeakerCard extends StatelessWidget {
  const _SpeakerCard({
    required this.index,
    required this.clause,
    required this.choice,
    required this.solution,
    required this.act,
  });

  final int index;
  final TruthClause clause;
  final bool? choice;
  final int? solution;
  final ValueChanged<String>? act;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final speaker = _name(index);
    final assignment = solution;
    final expected =
        assignment != null && TruthPuzzle.isTruthful(assignment, index);
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(13),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              container: true,
              header: true,
              child: Text(
                copy.truthLiesSpeaker(speaker),
                style: theme.textTheme.titleMedium,
              ),
            ),
            const SizedBox(height: 6),
            Text(_statement(copy, clause), style: theme.textTheme.bodyLarge),
            const SizedBox(height: 10),
            if (assignment == null)
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  for (final truthful in [true, false])
                    ChoiceChip(
                      selected: choice == truthful,
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      label: Semantics(
                        label: copy.truthLiesRoleFor(
                          speaker,
                          _role(copy, truthful),
                        ),
                        excludeSemantics: true,
                        child: Text(_role(copy, truthful)),
                      ),
                      onSelected: act == null || choice == truthful
                          ? null
                          : (_) => act!(TruthLiesRun.label(index, truthful)),
                    ),
                ],
              )
            else ...[
              Text(
                copy.truthLiesExpectedRole(_role(copy, expected)),
                style: theme.textTheme.titleSmall,
              ),
              if (choice != expected)
                Text(copy.truthLiesYourRole(_role(copy, choice!))),
              Text(
                clause.evaluate(assignment)
                    ? copy.truthLiesStatementTrue
                    : copy.truthLiesStatementFalse,
              ),
            ],
          ],
        ),
      ),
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
