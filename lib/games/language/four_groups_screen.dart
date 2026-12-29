import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/design/motion.dart';
import '../../l10n/generated/app_localizations.dart';
import '../framework/buffered_round_input.dart';
import '../framework/play/play.dart';
import '../framework/choice_training_screen.dart';
import 'four_groups_rules.dart';
import 'four_groups_session.dart';
import 'language_choice.dart';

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
    final language = languageForLocale(
      Localizations.localeOf(context),
      FourGroupsDeck.languages,
    );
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
      playRound: _play,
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

PlayRound _play(
  BuildContext context,
  FourGroupsRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);

  final puzzle = run.puzzle;
  final review = run.reviewing;
  final shown = review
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
  final small = MediaQuery.sizeOf(context).width < 350;
  final columns = small ? 3 : 4;
  final lives = run.mistakesAllowed - run.mistakes;
  final say = switch (run.lastGuess) {
    null => copy.fourGroupsPick,
    FourGroupsGuess.found => copy.fourGroupsFoundGroup,
    FourGroupsGuess.oneAway => copy.fourGroupsOneAway,
    FourGroupsGuess.wrong => copy.fourGroupsWrong,
  };
  PlayAsk ask(String title) => PlayAsk(
    title,
    note: copy.fourGroupsMistakes(lives),
    brief: PlayAsk.tight(context),
  );
  // With the last mistake gone there is nothing left to try.
  final lost = review && lives == 0;
  return PlayRound(
    ask: lost
        ? PlayAsk(copy.fourGroupsMistakes(0), brief: PlayAsk.tight(context))
        : ask(say),
    asks: [
      for (final title in [
        copy.fourGroupsPick,
        copy.fourGroupsFoundGroup,
        copy.fourGroupsOneAway,
        copy.fourGroupsWrong,
      ])
        ask(title),
    ],
    said: !review
        ? null
        : lost
        ? copy.fourGroupsMistakes(0)
        : say,
    lives: (lives, run.mistakesAllowed),
    // The groups are there to read.
    auto: false,
    minBoard: shown.length * 62 + (left.length / columns).ceil() * 58 + 24,
    action: FilledButton(
      onPressed: act != null && run.canApply(FourGroupsRun.submitAction)
          ? () => act(FourGroupsRun.submitAction)
          : null,
      child: Text(copy.fourGroupsSubmit, textAlign: TextAlign.center),
    ),
    board: BufferedRoundInput(
      run: run,
      send: act,
      builder: (context, queue) => Column(
        children: [
          for (final g in shown)
            Flexible(
              child: _Band(
                key: ValueKey('band-${run.round}-$g'),
                name: puzzle.groups[g].name,
                words: puzzle.groups[g].words,
                face: PlayTone.mixed[g % PlayTone.mixed.length],
                missed: !run.found.contains(g),
              ),
            ),
          if (left.isNotEmpty)
            Expanded(
              flex: math.max(1, (left.length / columns).ceil()),
              child: _Shake(
                tick: run.mistakes,
                child: PlayGrid(
                  count: left.length,
                  columns: columns,
                  maxAspect: 1.7,
                  builder: (context, i) {
                    final t = left[i];
                    final mine = run.selected.contains(t);
                    return PlayPiece(
                      order: i,
                      look: mine ? PieceLook.lit : PieceLook.idle,
                      face: PlayTheme.of(context).face(run.round),
                      selected: mine,
                      label: puzzle.tiles[t],
                      onTap: review
                          ? null
                          : () => queue(FourGroupsRun.tileAction(t)),
                      content: (look, ink) => PieceText(
                        puzzle.tiles[t].toUpperCase(),
                        color: ink,
                        size: 24,
                        least: 7,
                        pad: const EdgeInsets.symmetric(horizontal: 4),
                      ),
                    );
                  },
                ),
              ),
            ),
        ],
      ),
    ),
  );
}

/// A finished group: its words gather into one piece with their name. A group
/// the player did not find lies flat under a ring.
class _Band extends StatelessWidget {
  const _Band({
    super.key,
    required this.name,
    required this.words,
    required this.face,
    required this.missed,
  });

  final String name;
  final List<String> words;
  final Color face;
  final bool missed;

  @override
  Widget build(BuildContext context) {
    final band = Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxHeight: 92, maxWidth: 520),
        child: Semantics(
          container: true,
          liveRegion: true,
          child: CustomPaint(
            painter: SlabPainter(
              face: face,
              depth: missed ? 0 : 6,
              radius: 14,
              outline: PlayTheme.of(context).outline,
            ),
            child: Padding(
              padding: EdgeInsets.fromLTRB(10, 3, 10, missed ? 3 : 8),
              child: Row(
                children: [
                  missed
                      ? const Icon(
                          Icons.circle_outlined,
                          color: PlayTone.onFace,
                          size: 20,
                        )
                      : const VerdictMark(true, 1, PlayTone.onFace, 20),
                  Expanded(
                    child: Column(
                      children: [
                        Expanded(
                          flex: 5,
                          child: PieceText(
                            name.toUpperCase(),
                            color: PlayTone.onFace,
                            size: 20,
                            pad: const EdgeInsets.symmetric(horizontal: 6),
                          ),
                        ),
                        Expanded(
                          flex: 4,
                          child: PieceText(
                            words.map((word) => word.toUpperCase()).join(', '),
                            color: PlayTone.onFace,
                            size: 16,
                            least: 7,
                            pad: const EdgeInsets.symmetric(horizontal: 6),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    if (Motion.still(context)) return band;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Motion.of(context, MotionToken.fastSpatial),
      curve: Curves.easeOutBack,
      builder: (context, t, child) =>
          Transform.scale(scaleY: .4 + .6 * t, child: child),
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
