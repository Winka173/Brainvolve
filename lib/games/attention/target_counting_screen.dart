import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/paced_window.dart';
import '../framework/play/play.dart';
import '../framework/choice_training_screen.dart';
import 'difference_hunt_art.dart';
import 'difference_hunt_rules.dart';
import 'target_counting_rules.dart';
import 'target_counting_session.dart';

class TargetCountingScreen extends StatefulWidget {
  const TargetCountingScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final TargetCountingStore store;

  @override
  State<TargetCountingScreen> createState() => _TargetCountingScreenState();
}

class _TargetCountingScreenState extends State<TargetCountingScreen> {
  var _mode = TargetCountingMode.untimed;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final store = widget.store;
    return ChoiceTrainingScreen<
      TargetCountingRun,
      TargetCountingSession,
      TargetCountingConflict
    >(
      initialSeed: widget.initialSeed,
      title: copy.targetCountingTitle,
      introduction: copy.targetCountingIntro,
      resultTitle: copy.targetCountingResult,
      resultSummary: (copy, run) =>
          copy.choiceCorrectCount(run.hits, run.roundCount),
      tierDescription: (index) {
        final tier = TargetCountingTier.values[index];
        return copy.targetCountingScope(
          tier.rounds,
          tier.rows * tier.columns,
          tier.patches,
        );
      },
      setupExtra: _modePicker,
      practice: () => TargetCountingRun(
        TargetCountingDeck.practice(),
        TargetCountingMode.untimed,
      ),
      playRound: _play,
      actions: (
        active: store.activeTargetCounting,
        latest: store.latestTargetCounting,
        start: (seed, tier) => store.startTargetCounting(
          seed: seed,
          tier: TargetCountingTier.values[tier],
          mode: _mode,
        ),
        save: (session, action, elapsed) =>
            store.saveTargetCounting(session, action, activeMs: elapsed),
        saveTime: store.saveTargetCountingTime,
        discard: store.discardTargetCounting,
      ),
    );
  }

  Widget _modePicker(BuildContext context, bool locked) {
    final copy = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ChoiceHeading(copy.targetCountingMode),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final mode in TargetCountingMode.values)
              ChoiceChip(
                selected: _mode == mode,
                label: Text(
                  mode == TargetCountingMode.untimed
                      ? copy.targetCountingUntimed
                      : copy.targetCountingTimed,
                ),
                onSelected: locked ? null : (_) => setState(() => _mode = mode),
              ),
          ],
        ),
      ],
    );
  }
}

PlayRound _play(
  BuildContext context,
  TargetCountingRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);

  final puzzle = run.puzzle;
  final phase = run.phase;
  final tier = puzzle.tier;
  final prompt = copy.targetCountingPrompt(_target(copy, puzzle.target));
  final help = PlayAsk(
    prompt,
    note: run.timed
        ? copy.targetCountingWindow(tier.exposureMs / 1000)
        : copy.targetCountingStudyHelp,
  );
  final review = phase == CountingPhase.review;
  void Function()? go(String action) => act == null ? null : () => act(action);
  final shown = phase == CountingPhase.shown;
  return PlayRound(
    ask: switch (phase) {
      CountingPhase.ready => help,
      CountingPhase.shown => PlayAsk(prompt),
      CountingPhase.answer => PlayAsk(prompt),
      CountingPhase.review => PlayAsk(
        copy.targetCountingCorrect(puzzle.count),
        note: run.correct ? null : copy.targetCountingPicked(run.typed),
        line: copy.targetCountingBreakdown(_parts(puzzle), puzzle.count),
      ),
    },
    asks: [help],
    // The counted patches are worth a look.
    hold: 1800,
    minBoard: phase == CountingPhase.answer
        ? NumberStage.least(cue: false)
        : 230,
    time: shown && run.timed
        ? PlayTime(
            id: run.round,
            total: Duration(milliseconds: tier.exposureMs),
            left: Duration(milliseconds: run.remainingMs),
          )
        : null,
    action: switch (phase) {
      CountingPhase.ready => FilledButton(
        onPressed: go(TargetCountingRun.showAction),
        child: Text(copy.targetCountingShow, textAlign: TextAlign.center),
      ),
      CountingPhase.shown when !run.timed => FilledButton(
        onPressed: go(TargetCountingRun.hideAction),
        child: Text(copy.targetCountingHide, textAlign: TextAlign.center),
      ),
      CountingPhase.answer => FilledButton(
        onPressed: run.typed.isEmpty
            ? null
            : go(TargetCountingRun.submitAction),
        child: Text(copy.targetCountingCheck, textAlign: TextAlign.center),
      ),
      _ => null,
    },
    board: switch (phase) {
      CountingPhase.answer => NumberStage(
        run: run,
        send: act,
        can: run.canApply,
        face: PlayTheme.of(context).face(run.round),
        erase: TargetCountingRun.deleteAction,
        eraseLabel: copy.targetCountingDelete,
        check: TargetCountingRun.submitAction,
        slots: [
          TypeSlot(
            text: run.typed,
            label: run.typed.isEmpty
                ? copy.targetCountingEnter
                : copy.targetCountingDraft(run.typed),
          ),
        ],
      ),
      CountingPhase.shown when run.timed => PacedWindow(
        key: ValueKey(run.round),
        total: tier.exposureMs,
        left: run.remainingMs,
        onEnd: go(TargetCountingRun.hideAction),
        builder: (context, open) => _Garden(puzzle, run.round, hidden: !open),
      ),
      _ => _Garden(
        puzzle,
        run.round,
        hidden: phase == CountingPhase.ready,
        highlight: review,
      ),
    },
  );
}

/// The patches: closed wells until they are shown.
class _Garden extends StatelessWidget {
  const _Garden(
    this.puzzle,
    this.round, {
    this.hidden = false,
    this.highlight = false,
  });

  final CountingScene puzzle;
  final int round;
  final bool hidden, highlight;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final grid = PlayGrid(
      count: puzzle.scene.length,
      columns: puzzle.tier.columns,
      maxWidth: 130,
      maxAspect: 1.2,
      builder: (context, i) {
        if (hidden) {
          return PlayPiece(
            quick: true,
            face: PlayTheme.of(context).face(round),
            look: PieceLook.idle,
          );
        }
        final tile = puzzle.scene[i];
        final counts = tile.item == puzzle.target;
        return PlayPiece(
          quick: true,
          face: highlight && counts ? PlayTone.lit : PlayTone.plain,
          look: highlight && !counts ? PieceLook.rest : PieceLook.idle,
          label: copy.targetCountingPatch(i + 1, _contents(copy, tile)),
          content: (look, ink) => Theme(
            data: Theme.of(context).copyWith(colorScheme: _daylight),
            child: FittedBox(child: GardenSceneIcon(tile)),
          ),
        );
      },
    );
    return hidden ? ExcludeSemantics(child: grid) : grid;
  }

  /// The garden's colours on a plain card, the same in light and dark.
  static final _daylight = const ColorScheme.light().copyWith(
    onSurfaceVariant: PlayTone.onFace,
    primary: const Color(0xff23855a),
    tertiary: const Color(0xffc2410c),
    secondaryContainer: const Color(0xffe3d3a8),
    surface: PlayTone.plain,
  );
}

String _parts(CountingScene puzzle) => puzzle.scene
    .where((item) => item.item == puzzle.target)
    .map((item) => item.detail)
    .join(' + ');

String _target(AppLocalizations copy, GardenDetail target) => switch (target) {
  GardenDetail.flowers => copy.targetCountingFlowers,
  GardenDetail.stones => copy.targetCountingStones,
  GardenDetail.mushrooms => copy.targetCountingSpots,
  GardenDetail.lantern => copy.targetCountingSlits,
  GardenDetail.reeds => copy.targetCountingReeds,
  GardenDetail.pond => copy.targetCountingPads,
  GardenDetail.empty => throw StateError(
    'Empty patches cannot be a count target.',
  ),
};

String _contents(AppLocalizations copy, SceneTile tile) => switch (tile.item) {
  GardenDetail.empty => copy.differenceHuntEmpty,
  GardenDetail.flowers => copy.differenceHuntFlowers(tile.detail),
  GardenDetail.stones => copy.differenceHuntStones(tile.detail),
  GardenDetail.mushrooms => copy.differenceHuntMushrooms(tile.detail),
  GardenDetail.lantern => copy.differenceHuntLantern(tile.detail),
  GardenDetail.reeds => copy.differenceHuntReeds(tile.detail),
  GardenDetail.pond => copy.differenceHuntPond(tile.detail),
};
