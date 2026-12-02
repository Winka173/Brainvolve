import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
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
      buildBoard: _board,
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

List<Widget> _board(
  BuildContext context,
  DetectiveLogicRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final puzzle = run.puzzle;
  final vietnamese = Localizations.localeOf(context).languageCode == 'vi';
  String text(CaseText value) => vietnamese ? value.vi : value.en;
  final cited = run.proof;
  final verdict = run.suspect;
  return [
    ChoiceHeading(text(puzzle.file.title)),
    const SizedBox(height: 7),
    Text(text(puzzle.file.brief)),
    const SizedBox(height: 14),
    if (run.reviewing) ...[
      ChoiceHeading(
        copy.detectiveLogicVerdict(
          puzzle.person(puzzle.solution),
          run.roundPoints,
        ),
      ),
      const SizedBox(height: 4),
      Text(copy.detectiveLogicYourVerdict(puzzle.person(verdict!))),
      Text(
        run.supported
            ? copy.detectiveLogicProofSupported
            : copy.detectiveLogicProofWeak(
                puzzle.candidates(cited).map(puzzle.person).join(', '),
              ),
      ),
      const SizedBox(height: 4),
      Text(
        copy.detectiveLogicExampleProof(
          puzzle.minimumProof.length,
          puzzle.minimumProof
              .map((clue) => text(puzzle.evidence(clue).source))
              .join(', '),
        ),
      ),
      const SizedBox(height: 12),
    ],
    ChoiceHeading(copy.detectiveLogicEvidence),
    const SizedBox(height: 5),
    if (!run.reviewing) Text(copy.detectiveLogicCitePrompt(cited.length)),
    const SizedBox(height: 6),
    for (var index = 0; index < puzzle.clues.length; index++)
      Padding(
        padding: const EdgeInsets.only(bottom: 7),
        child: _evidenceCard(
          context,
          run,
          index,
          text,
          act == null ? null : () => act(DetectiveLogicRun.cite(index)),
        ),
      ),
    const SizedBox(height: 8),
    ChoiceHeading(copy.detectiveLogicDossiers),
    const SizedBox(height: 5),
    for (var index = 0; index < puzzle.suspects.length; index++)
      Padding(
        padding: const EdgeInsets.only(bottom: 7),
        child: _personCard(
          context,
          run,
          index,
          text,
          act == null ? null : () => act(DetectiveLogicRun.choose(index)),
        ),
      ),
    if (!run.reviewing) ...[
      const SizedBox(height: 7),
      FilledButton(
        onPressed: act != null && run.canApply(DetectiveLogicRun.gradeAction)
            ? () => act(DetectiveLogicRun.gradeAction)
            : null,
        child: Text(copy.detectiveLogicCheck),
      ),
    ],
  ];
}

Widget _evidenceCard(
  BuildContext context,
  DetectiveLogicRun run,
  int index,
  String Function(CaseText) text,
  VoidCallback? choose,
) {
  final copy = AppLocalizations.of(context);
  final theme = Theme.of(context);
  final colors = theme.colorScheme;
  final puzzle = run.puzzle;
  final info = puzzle.evidence(index);
  final cited = run.proof.contains(index);
  final title = copy.detectiveLogicEvidenceName(index + 1, text(info.source));
  final report = text(info.report);
  final description = info.checks
      .map((check) {
        final field = puzzle.file.ledger[check.field];
        return copy.detectiveLogicFact(
          text(field.label),
          check.values.map((value) => text(field.values[value])).join(' / '),
        );
      })
      .join(' · ');
  final rule = info.checks.length == 1
      ? copy.detectiveLogicOneRule(description)
      : info.any
      ? copy.detectiveLogicAnyRule(description)
      : copy.detectiveLogicAllRule(description);
  final caption = '$title. $report $rule';
  final content = Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(title, style: theme.textTheme.titleSmall),
      const SizedBox(height: 4),
      Text(report, style: theme.textTheme.bodyMedium),
      const SizedBox(height: 4),
      Text(rule, style: theme.textTheme.bodySmall),
      if (cited) ...[
        const SizedBox(height: 4),
        Text(copy.detectiveLogicCited, style: theme.textTheme.labelLarge),
      ],
    ],
  );
  if (run.reviewing) {
    return Semantics(
      container: true,
      excludeSemantics: true,
      label: cited ? '$caption. ${copy.detectiveLogicCited}' : caption,
      child: _ReadOnlyCard(content: content, fill: colors.surfaceContainerLow),
    );
  }
  return MergeSemantics(
    child: Semantics(
      checked: cited,
      child: OutlinedButton(
        onPressed: choose,
        style: OutlinedButton.styleFrom(
          alignment: AlignmentDirectional.centerStart,
          foregroundColor: colors.onSurface,
          padding: const EdgeInsets.all(11),
          backgroundColor: cited ? colors.primaryContainer : null,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        child: Semantics(
          label: caption,
          excludeSemantics: true,
          child: content,
        ),
      ),
    ),
  );
}

Widget _personCard(
  BuildContext context,
  DetectiveLogicRun run,
  int index,
  String Function(CaseText) text,
  VoidCallback? choose,
) {
  final copy = AppLocalizations.of(context);
  final theme = Theme.of(context);
  final colors = theme.colorScheme;
  final puzzle = run.puzzle;
  final selected = run.suspect == index;
  final label = copy.detectiveLogicDossier(puzzle.person(index));
  final notes = puzzle.file.ledger
      .map((field) {
        final item = field.values[field.notes[puzzle.suspects[index]]];
        return copy.detectiveLogicFact(text(field.label), text(item));
      })
      .join(' · ');
  final matches = index == puzzle.solution;
  final excludedBy = [
    for (var clue = 0; clue < puzzle.clues.length; clue++)
      if (!puzzle.fits(index, clue)) text(puzzle.evidence(clue).source),
  ];
  final outcome = matches
      ? copy.detectiveLogicMatches
      : copy.detectiveLogicExcluded(excludedBy.join(', '));
  final content = Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(label, style: theme.textTheme.titleSmall),
      const SizedBox(height: 5),
      Text(notes, style: theme.textTheme.bodyMedium),
      if (run.reviewing) ...[const SizedBox(height: 5), Text(outcome)],
    ],
  );
  final caption = '$label · $notes';
  if (run.reviewing) {
    return Semantics(
      container: true,
      excludeSemantics: true,
      label: '$caption. $outcome',
      child: _ReadOnlyCard(
        content: content,
        fill: matches ? colors.primaryContainer : colors.surfaceContainerLow,
      ),
    );
  }
  return MergeSemantics(
    child: Semantics(
      checked: selected,
      inMutuallyExclusiveGroup: true,
      child: OutlinedButton(
        onPressed: choose,
        style: OutlinedButton.styleFrom(
          alignment: AlignmentDirectional.centerStart,
          foregroundColor: colors.onSurface,
          padding: const EdgeInsets.all(11),
          backgroundColor: selected ? colors.primaryContainer : null,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        child: Semantics(
          label: caption,
          excludeSemantics: true,
          child: Row(
            children: [
              Expanded(child: content),
              if (selected) const Icon(Icons.check_rounded, size: 17),
            ],
          ),
        ),
      ),
    ),
  );
}

class _ReadOnlyCard extends StatelessWidget {
  const _ReadOnlyCard({required this.content, required this.fill});

  final Widget content;
  final Color fill;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: fill,
      borderRadius: BorderRadius.circular(12),
    ),
    child: Padding(padding: const EdgeInsets.all(11), child: content),
  );
}
