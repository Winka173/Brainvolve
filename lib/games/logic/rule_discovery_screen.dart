import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/buffered_round_input.dart';
import '../framework/choice_training_screen.dart';
import '../framework/play/play.dart';
import '../memory/memory_matrix_rules.dart';
import '../memory/trait_emblem.dart';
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
      playRound: _play,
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

PlayRound _play(
  BuildContext context,
  RuleDiscoveryRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final puzzle = run.puzzle;
  final help = switch (puzzle.tier) {
    RuleDiscoveryTier.starter => copy.ruleDiscoveryStarterRules,
    RuleDiscoveryTier.standard => copy.ruleDiscoveryStandardRules,
    RuleDiscoveryTier.advanced => copy.ruleDiscoveryAdvancedRules,
  };
  final ask = PlayAsk(copy.ruleDiscoveryClassify, brief: true);
  final grade = copy.ruleDiscoveryGrade(run.matches, puzzle.profiles.length);
  final rule = _rule(copy, puzzle.answer);
  final review = PlayAsk(rule, brief: true);
  final probes = (puzzle.profiles.length / 2).ceil();
  return PlayRound(
    ask: run.reviewing ? review : ask,
    asks: [ask, review],
    said: run.reviewing
        ? saidVerdict(
            context,
            run.correct,
            '$grade. ${copy.ruleDiscoverySolution}. $rule',
          )
        : null,
    // The rule is worth reading after a right answer too.
    auto: false,
    minBoard: 140 + probes * 108,
    board: BufferedRoundInput(
      key: ValueKey(run.round),
      run: run,
      send: act,
      builder: (context, queue) => _Table(run: run, send: queue),
    ),
    action: Row(
      spacing: 8,
      children: [
        Expanded(
          child: FilledButton(
            onPressed: act != null && run.canApply(RuleDiscoveryRun.gradeAction)
                ? () => act(RuleDiscoveryRun.gradeAction)
                : null,
            child: Text(copy.ruleDiscoveryCheck, textAlign: TextAlign.center),
          ),
        ),
        Builder(
          builder: (context) => IconButton(
            tooltip: copy.ruleDiscoverySolution,
            constraints: const BoxConstraints(minWidth: 52, minHeight: 52),
            iconSize: 28,
            color: PlayTheme.of(context).action,
            onPressed: () => showPlayNotes(
              context,
              title: copy.ruleDiscoverySolution,
              lines: [help],
            ),
            icon: const Icon(Icons.menu_book_rounded),
          ),
        ),
      ],
    ),
  );
}

/// The examples sorted by whether they fit, over the new cards.
class _Table extends StatelessWidget {
  const _Table({required this.run, required this.send});

  final RuleDiscoveryRun run;
  final ValueChanged<String>? send;

  @override
  Widget build(BuildContext context) {
    final puzzle = run.puzzle;
    final count = puzzle.profiles.length;
    final examples = Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 10,
      children: [
        for (final fits in [true, false])
          Expanded(
            // The side with more examples gets more room.
            flex: math.max(
              2,
              puzzle.examples.where((one) => one.fits == fits).length,
            ),
            child: _Examples(puzzle: puzzle, fits: fits),
          ),
      ],
    );
    return LayoutBuilder(
      builder: (context, box) {
        final wide =
            PlayFrame.sideways(context) ||
            box.maxWidth >= 700 && box.maxWidth > box.maxHeight * 1.2;
        // A tablet has room for larger cards.
        final grow = box.maxWidth >= 600 ? 1.4 : 1.0;
        final across = count <= 2 && !wide ? 1 : 2;
        final rows = (count / across).ceil();
        final probes = Column(
          spacing: 10,
          children: [
            for (var row = 0; row < rows; row++)
              Expanded(
                child: Row(
                  spacing: 10,
                  children: [
                    for (
                      var i = row * across;
                      i < row * across + across && i < count;
                      i++
                    )
                      Expanded(
                        child: _Probe(run: run, index: i, send: send),
                      ),
                  ],
                ),
              ),
          ],
        );
        if (wide) {
          return Row(
            spacing: 14,
            children: [
              Expanded(flex: 4, child: examples),
              Expanded(flex: 5, child: probes),
            ],
          );
        }
        final room = math.min(
          box.maxHeight,
          (rows * (across == 1 ? 150.0 : 132.0) + 230) * grow,
        );
        return Center(
          child: SizedBox(
            height: room,
            child: Column(
              spacing: 14,
              children: [
                Expanded(child: examples),
                SizedBox(
                  height: math.min(
                    rows * (across == 1 ? 150.0 : 124.0) * grow,
                    room * .66,
                  ),
                  child: probes,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// The examples on one side of the rule, on a tray with its name.
class _Examples extends StatelessWidget {
  const _Examples({required this.puzzle, required this.fits});

  final RuleDiscoveryPuzzle puzzle;
  final bool fits;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final tone = PlayTheme.of(context);
    final cards = [
      for (final (i, example) in puzzle.examples.indexed)
        if (example.fits == fits) (i, example.profile),
    ];
    return PlayWell(
      radius: 18,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 6, 8, 8),
        child: Column(
          spacing: 6,
          children: [
            ExcludeSemantics(
              child: SizedBox(
                height: 24,
                child: PieceText(
                  _label(copy, fits),
                  color: tone.ink,
                  size: 18,
                  pad: EdgeInsets.zero,
                ),
              ),
            ),
            Expanded(
              child: LayoutBuilder(
                builder: (context, box) => Stack(
                  children: [
                    for (final (at, rect) in packPieces(
                      cards.length,
                      box.biggest,
                      gap: 6,
                      minAspect: .5,
                      maxAspect: 1,
                      maxWidth: 170,
                    ).indexed)
                      Positioned.fromRect(
                        rect: rect,
                        child: Semantics(
                          container: true,
                          image: true,
                          label:
                              '${copy.ruleDiscoveryExample(cards[at].$1 + 1, _label(copy, fits))} '
                              '${_traits(copy, puzzle, cards[at].$2)}',
                          child: CellPiece(
                            child: _emblem(context, puzzle, cards[at].$2),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A new card with the two things it can be.
class _Probe extends StatelessWidget {
  const _Probe({required this.run, required this.index, required this.send});

  final RuleDiscoveryRun run;
  final int index;
  final ValueChanged<String>? send;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final puzzle = run.puzzle;
    final profile = puzzle.profiles[index];
    final choice = run.response(index);
    final truth = puzzle.answer.fits(profile);
    PieceLook look(bool fits) => !run.reviewing
        ? (choice == fits ? PieceLook.lit : PieceLook.idle)
        : fits == truth
        ? (choice == fits ? PieceLook.right : PieceLook.answer)
        : choice == fits
        ? PieceLook.wrong
        : PieceLook.rest;
    return Row(
      spacing: 6,
      children: [
        Expanded(
          flex: 7,
          child: Semantics(
            container: true,
            image: true,
            label: [
              '${copy.ruleDiscoveryUnknown(index + 1)} '
                  '${_traits(copy, puzzle, profile)}',
              if (run.reviewing)
                copy.ruleDiscoveryReview(
                  _label(copy, truth),
                  _label(copy, choice!),
                ),
            ].join('. '),
            child: Center(
              child: AspectRatio(
                aspectRatio: puzzle.tier.traits > 3 ? .85 : 1.1,
                child: CellPiece(child: _emblem(context, puzzle, profile)),
              ),
            ),
          ),
        ),
        Expanded(
          flex: 6,
          child: PlayPad(
            size: 19,
            gap: 5,
            direction: Directionality.of(context),
            face: PlayTheme.of(context).face(run.round),
            rows: [
              for (final fits in [true, false])
                [
                  PadKey(
                    text: _label(copy, fits),
                    label: copy.ruleDiscoveryClassifyItem(
                      index + 1,
                      _label(copy, fits),
                    ),
                    look: look(fits),
                    selected: choice == fits,
                    onTap: send == null || run.reviewing || choice == fits
                        ? null
                        : () => send!(RuleDiscoveryRun.classify(index, fits)),
                  ),
                ],
            ],
          ),
        ),
      ],
    );
  }
}

Widget _emblem(BuildContext context, RuleDiscoveryPuzzle puzzle, int profile) {
  final roomy = MediaQuery.sizeOf(context).shortestSide >= 600;
  bool has(DiscoveryTrait trait) => RuleDiscoveryPuzzle.has(profile, trait);
  bool asked(DiscoveryTrait trait) => trait.index < puzzle.tier.traits;
  return TraitEmblem(
    shape: has(DiscoveryTrait.shape) ? MatrixShape.square : MatrixShape.circle,
    texture: has(DiscoveryTrait.texture)
        ? MatrixTexture.dots
        : MatrixTexture.stripes,
    quantity: has(DiscoveryTrait.quantity) ? 2 : 1,
    large: !asked(DiscoveryTrait.size) || has(DiscoveryTrait.size),
    frames: asked(DiscoveryTrait.frame) && has(DiscoveryTrait.frame) ? 2 : 1,
    badge: asked(DiscoveryTrait.badge)
        ? (has(DiscoveryTrait.badge) ? 'Q' : 'P')
        : null,
    pad: 4,
    most: !asked(DiscoveryTrait.size)
        ? 72
        : roomy
        ? 46
        : 30,
    ink: PlayTone.onFace,
  );
}

String _traits(
  AppLocalizations copy,
  RuleDiscoveryPuzzle puzzle,
  int profile,
) => DiscoveryTrait.values
    .take(puzzle.tier.traits)
    .map(
      (trait) => _claim(copy, (
        trait: trait,
        choice: RuleDiscoveryPuzzle.has(profile, trait),
      )),
    )
    .join(' · ');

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
