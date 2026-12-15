import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/design/motion.dart';
import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import 'four_groups_rules.dart';
import 'four_groups_session.dart';
import 'word_builder_rules.dart';

class FourGroupsScreen extends StatelessWidget {
  const FourGroupsScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final FourGroupsStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final language = Localizations.localeOf(context).languageCode == 'vi'
        ? WordLanguage.vietnamese
        : WordLanguage.english;
    return ChoiceTrainingScreen<
      FourGroupsRun,
      FourGroupsSession,
      FourGroupsConflict
    >(
      initialSeed: initialSeed,
      title: copy.fourGroupsTitle,
      introduction: copy.fourGroupsIntro,
      resultTitle: copy.fourGroupsResult,
      resultSummary: (copy, run) =>
          copy.fourGroupsResultSummary(run.groupsFound),
      tierDescription: (index) {
        final tier = FourGroupsTier.values[index];
        return copy.fourGroupsScope(tier.rounds, tier.groups, tier.mistakes);
      },
      practice: () => FourGroupsRun(FourGroupsDeck.practice(language), 4),
      buildBoard: _board,
      actions: (
        active: store.activeFourGroups,
        latest: store.latestFourGroups,
        start: (seed, tier) => store.startFourGroups(
          seed: seed,
          tier: FourGroupsTier.values[tier],
          language: language,
        ),
        save: (session, action, elapsed) =>
            store.saveFourGroups(session, action, activeMs: elapsed),
        saveTime: store.saveFourGroupsTime,
        discard: store.discardFourGroups,
      ),
    );
  }
}

const _bands = [
  Color(0xfffde68a),
  Color(0xffa7f3d0),
  Color(0xffbfdbfe),
  Color(0xffe9d5ff),
];

List<Widget> _board(
  BuildContext context,
  FourGroupsRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final theme = Theme.of(context);
  final puzzle = run.puzzle;
  final shown = run.reviewing
      ? [
          ...run.found,
          for (var g = 0; g < puzzle.groups.length; g++)
            if (!run.found.contains(g)) g,
        ]
      : run.found;
  final left = [
    for (var t = 0; t < puzzle.tiles.length; t++)
      if (!shown.contains(puzzle.groupOf(puzzle.tiles[t]))) t,
  ];
  final input = run.reviewing ? null : act;
  return [
    Text(copy.languageContentReview, style: theme.textTheme.bodySmall),
    const SizedBox(height: 8),
    ChoiceHeading(copy.fourGroupsMistakes(run.mistakesAllowed - run.mistakes)),
    const SizedBox(height: 4),
    Semantics(
      liveRegion: true,
      child: Text(switch (run.lastGuess) {
        null => copy.fourGroupsPick,
        FourGroupsGuess.found => copy.fourGroupsFoundGroup,
        FourGroupsGuess.oneAway => copy.fourGroupsOneAway,
        FourGroupsGuess.wrong => copy.fourGroupsWrong,
      }),
    ),
    const SizedBox(height: 12),
    for (final (i, g) in shown.indexed)
      _Band(
        key: ValueKey('band-${run.round}-$g'),
        name: puzzle.groups[g].name,
        words: puzzle.groups[g].words,
        colour: _bands[g % _bands.length],
        missed: !run.found.contains(g),
        order: i,
      ),
    if (left.isNotEmpty)
      _Shake(
        tick: run.mistakes,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width = (constraints.maxWidth - 3 * 6) / 4;
            return Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final t in left)
                  SizedBox(
                    width: width < 64 ? (constraints.maxWidth - 6) / 2 : width,
                    child: _WordTile(
                      word: puzzle.tiles[t],
                      selected: run.selected.contains(t),
                      onTap:
                          input != null &&
                              run.canApply(FourGroupsRun.tileAction(t))
                          ? () => input(FourGroupsRun.tileAction(t))
                          : null,
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    if (!run.reviewing) ...[
      const SizedBox(height: 12),
      FilledButton(
        onPressed: input != null && run.canApply(FourGroupsRun.submitAction)
            ? () => input(FourGroupsRun.submitAction)
            : null,
        child: Text(copy.fourGroupsSubmit),
      ),
    ],
  ];
}

class _WordTile extends StatelessWidget {
  const _WordTile({
    required this.word,
    required this.selected,
    required this.onTap,
  });

  final String word;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      selected: selected,
      label: word,
      excludeSemantics: true,
      onTap: onTap,
      child: AnimatedScale(
        scale: selected ? .95 : 1,
        duration: const Duration(milliseconds: 120),
        child: Material(
          color: selected ? scheme.primary : scheme.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(12),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 56),
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(6),
                  child: Text(
                    word.toUpperCase(),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: selected ? scheme.onPrimary : scheme.onSurface,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A found group: its words gather into one coloured band with the name.
class _Band extends StatelessWidget {
  const _Band({
    super.key,
    required this.name,
    required this.words,
    required this.colour,
    required this.missed,
    required this.order,
  });

  final String name;
  final List<String> words;
  final Color colour;
  final bool missed;
  final int order;

  @override
  Widget build(BuildContext context) {
    final band = Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: missed ? colour.withValues(alpha: .55) : colour,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Semantics(
        liveRegion: true,
        child: Column(
          children: [
            Text(
              name.toUpperCase(),
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontWeight: FontWeight.w900,
                color: Color(0xff1f2937),
              ),
            ),
            Text(
              words.map((w) => w.toUpperCase()).join(', '),
              textAlign: TextAlign.center,
              style: const TextStyle(color: Color(0xff1f2937)),
            ),
          ],
        ),
      ),
    );
    if (Motion.still(context)) return band;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Motion.of(context, MotionToken.fastSpatial),
      curve: Curves.easeOutBack,
      builder: (context, t, child) => Transform.scale(
        scaleY: .4 + .6 * t,
        child: Opacity(opacity: t.clamp(0, 1), child: child),
      ),
      child: band,
    );
  }
}

/// Shakes its child sideways once whenever [tick] goes up.
class _Shake extends StatelessWidget {
  const _Shake({required this.tick, required this.child});

  final int tick;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (tick == 0 || Motion.still(context)) return child;
    return TweenAnimationBuilder<double>(
      key: ValueKey(tick),
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 360),
      builder: (context, t, child) => Transform.translate(
        offset: Offset(10 * math.sin(t * math.pi * 4) * (1 - t), 0),
        child: child,
      ),
      child: child,
    );
  }
}
