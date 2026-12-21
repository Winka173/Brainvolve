import 'package:flutter/material.dart';

import '../framework/candy_mark.dart';
import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import '../memory/memory_matrix_grid.dart';
import '../memory/memory_matrix_rules.dart';
import 'rule_discovery_rules.dart';
import 'rule_discovery_session.dart';

class RuleDiscoveryScreen extends StatelessWidget {
  const RuleDiscoveryScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final RuleDiscoveryStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      RuleDiscoveryRun,
      RuleDiscoverySession,
      RuleDiscoveryConflict
    >(
      initialSeed: initialSeed,
      title: copy.ruleDiscoveryTitle,
      introduction: copy.ruleDiscoveryIntro,
      resultTitle: copy.ruleDiscoveryResult,
      resultSummary: (copy, run) =>
          copy.ruleDiscoveryGrade(run.hits, run.answers),
      tierDescription: (index) {
        final tier = RuleDiscoveryTier.values[index];
        return copy.ruleDiscoveryScope(tier.rounds, tier.traits, tier.probes);
      },
      practice: () => RuleDiscoveryRun(RuleDiscoveryDeck.practice()),
      buildBoard: _board,
      actions: (
        active: store.activeRuleDiscovery,
        latest: store.latestRuleDiscovery,
        start: (seed, tier) => store.startRuleDiscovery(
          seed: seed,
          tier: RuleDiscoveryTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveRuleDiscovery(session, action, activeMs: elapsed),
        saveTime: store.saveRuleDiscoveryTime,
        discard: store.discardRuleDiscovery,
      ),
    );
  }
}

List<Widget> _board(
  BuildContext context,
  RuleDiscoveryRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final theme = Theme.of(context);
  final colors = theme.colorScheme;
  final puzzle = run.puzzle;
  final tier = puzzle.tier;
  return [
    ChoiceHeading(copy.ruleDiscoveryExamples),
    const SizedBox(height: 6),
    Text(switch (tier) {
      RuleDiscoveryTier.starter => copy.ruleDiscoveryStarterRules,
      RuleDiscoveryTier.standard => copy.ruleDiscoveryStandardRules,
      RuleDiscoveryTier.advanced => copy.ruleDiscoveryAdvancedRules,
    }),
    const SizedBox(height: 9),
    _cardGrid([
      for (final (index, example) in puzzle.examples.indexed)
        _ProfileCard(
          profile: example.profile,
          traits: tier.traits,
          status: copy.ruleDiscoveryExample(
            index + 1,
            _label(copy, example.fits),
          ),
          fill: example.fits
              ? colors.primaryContainer
              : colors.surfaceContainerLow,
        ),
    ]),
    const SizedBox(height: 16),
    if (run.reviewing) ...[
      ChoiceHeading(copy.ruleDiscoverySolution),
      const SizedBox(height: 6),
      Text(_rule(copy, puzzle.answer), style: theme.textTheme.titleMedium),
      const SizedBox(height: 9),
      Text(copy.ruleDiscoveryGrade(run.matches, puzzle.profiles.length)),
    ] else
      ChoiceHeading(copy.ruleDiscoveryClassify),
    const SizedBox(height: 7),
    _cardGrid([
      for (final (index, profile) in puzzle.profiles.indexed)
        _ProfileCard(
          profile: profile,
          traits: tier.traits,
          status: copy.ruleDiscoveryUnknown(index + 1),
          fill:
              run.reviewing &&
                  run.response(index) != puzzle.answer.fits(profile)
              ? colors.errorContainer
              : colors.surfaceContainerLow,
          footer: run.reviewing
              ? Text(
                  copy.ruleDiscoveryReview(
                    _label(copy, puzzle.answer.fits(profile)),
                    _label(copy, run.response(index)!),
                  ),
                )
              : Wrap(
                  spacing: 5,
                  runSpacing: 3,
                  children: [
                    for (final fits in [true, false])
                      MergeSemantics(
                        child: Semantics(
                          checked: run.response(index) == fits,
                          inMutuallyExclusiveGroup: true,
                          child: OutlinedButton(
                            onPressed: act == null
                                ? null
                                : () => act(
                                    RuleDiscoveryRun.classify(index, fits),
                                  ),
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(48, 48),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                              ),
                              backgroundColor: run.response(index) == fits
                                  ? colors.primaryContainer
                                  : null,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Flexible(
                                  child: Text(
                                    _label(copy, fits),
                                    semanticsLabel: copy
                                        .ruleDiscoveryClassifyItem(
                                          index + 1,
                                          _label(copy, fits),
                                        ),
                                  ),
                                ),
                                if (run.response(index) == fits) ...[
                                  const SizedBox(width: 4),
                                  const Icon(CandyIcons.check, size: 14),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
        ),
    ]),
    if (!run.reviewing) ...[
      const SizedBox(height: 13),
      FilledButton(
        onPressed: act == null || !run.canApply(RuleDiscoveryRun.gradeAction)
            ? null
            : () => act(RuleDiscoveryRun.gradeAction),
        child: Text(copy.ruleDiscoveryCheck),
      ),
    ],
  ];
}

Widget _cardGrid(List<Widget> cards) => LayoutBuilder(
  builder: (context, constraints) {
    const gap = 8.0;
    final width = constraints.maxWidth;
    final cardWidth = width < 480 ? width : (width - gap) / 2;
    return Wrap(
      spacing: gap,
      runSpacing: gap,
      children: [
        for (final card in cards) SizedBox(width: cardWidth, child: card),
      ],
    );
  },
);

class _ProfileCard extends StatelessWidget {
  const _ProfileCard({
    required this.profile,
    required this.traits,
    required this.status,
    required this.fill,
    this.footer,
  });

  final int profile;
  final int traits;
  final String status;
  final Color fill;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    bool value(DiscoveryTrait trait) => RuleDiscoveryPuzzle.has(profile, trait);
    final description = DiscoveryTrait.values
        .take(traits)
        .map((trait) => _claim(copy, (trait: trait, choice: value(trait))))
        .join(' · ');
    final (shape, texture) = (
      value(DiscoveryTrait.shape) ? MatrixShape.square : MatrixShape.circle,
      value(DiscoveryTrait.texture)
          ? MatrixTexture.dots
          : MatrixTexture.stripes,
    );
    final doubleFrame =
        traits > DiscoveryTrait.frame.index && value(DiscoveryTrait.frame);
    final frame = Border.all(color: colors.outline);
    final size = value(DiscoveryTrait.size) ? 31.0 : 22.0;
    final contents = Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      runSpacing: 2,
      spacing: 4,
      children: [
        for (
          var count = 0;
          count < (value(DiscoveryTrait.quantity) ? 2 : 1);
          count++
        )
          SizedBox.square(
            dimension: size,
            child: MemoryMatrixToken(shape: shape, texture: texture),
          ),
        if (traits > DiscoveryTrait.badge.index)
          Text(
            value(DiscoveryTrait.badge) ? 'Q' : 'P',
            style: theme.textTheme.labelLarge,
          ),
      ],
    );
    final card = DecoratedBox(
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(9),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ExcludeSemantics(
              child: Text(status, style: theme.textTheme.titleSmall),
            ),
            const SizedBox(height: 5),
            ExcludeSemantics(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(5),
                  border: frame,
                ),
                child: Padding(
                  padding: const EdgeInsets.all(2),
                  child: doubleFrame
                      ? DecoratedBox(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(3),
                            border: frame,
                          ),
                          child: contents,
                        )
                      : contents,
                ),
              ),
            ),
            const SizedBox(height: 5),
            ExcludeSemantics(
              child: Text(description, style: theme.textTheme.bodySmall),
            ),
            if (footer case final footer?) ...[
              const SizedBox(height: 3),
              footer,
            ],
          ],
        ),
      ),
    );
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: '$status $description',
      child: card,
    );
  }
}

String _label(AppLocalizations copy, bool fits) =>
    fits ? copy.ruleDiscoveryFits : copy.ruleDiscoveryDoesNotFit;

String _claim(AppLocalizations copy, DiscoveryLiteral literal) {
  final positive = literal.choice;
  final (trait, value) = switch (literal.trait) {
    DiscoveryTrait.shape => (
      copy.shapeDeductionShape,
      positive ? copy.dualMemorySquare : copy.dualMemoryCircle,
    ),
    DiscoveryTrait.texture => (
      copy.shapeDeductionTexture,
      positive ? copy.memoryMatrixDots : copy.memoryMatrixStripes,
    ),
    DiscoveryTrait.quantity => (
      copy.shapeDeductionQuantity,
      positive ? '2' : '1',
    ),
    DiscoveryTrait.size => (
      copy.shapeDeductionSize,
      positive ? copy.shapeDeductionLarge : copy.shapeDeductionSmall,
    ),
    DiscoveryTrait.frame => (
      copy.ruleDiscoveryFrame,
      positive ? copy.ruleDiscoveryDouble : copy.ruleDiscoverySingle,
    ),
    DiscoveryTrait.badge => (copy.ruleDiscoveryBadge, positive ? 'Q' : 'P'),
  };
  return copy.shapeDeductionControl(trait, value);
}

String _rule(AppLocalizations copy, DiscoveryRule answer) {
  final claims = answer.terms.map((term) => _claim(copy, term)).toList();
  return switch (answer.relation) {
    DiscoveryRelation.one => copy.ruleDiscoveryOne(claims[0]),
    DiscoveryRelation.both => copy.ruleDiscoveryBoth(claims[0], claims[1]),
    DiscoveryRelation.either => copy.ruleDiscoveryEither(claims[0], claims[1]),
    DiscoveryRelation.exactlyOne => copy.ruleDiscoveryExactlyOne(
      claims[0],
      claims[1],
    ),
    DiscoveryRelation.majority => copy.ruleDiscoveryMajority(
      claims[0],
      claims[1],
      claims[2],
    ),
  };
}
