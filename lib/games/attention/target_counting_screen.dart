import 'package:flutter/material.dart';
import '../framework/candy_mark.dart';
import 'package:flutter/services.dart';

import '../../l10n/generated/app_localizations.dart';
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
      buildBoard: _board,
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

List<Widget> _board(
  BuildContext context,
  TargetCountingRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final puzzle = run.puzzle;
  final target = _target(copy, puzzle.target);
  return [
    ChoiceHeading(copy.targetCountingPrompt(target)),
    const SizedBox(height: 7),
    switch (run.phase) {
      CountingPhase.ready => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            run.timed
                ? copy.targetCountingWindow(puzzle.tier.exposureMs / 1000)
                : copy.targetCountingStudyHelp,
          ),
          const SizedBox(height: 11),
          FilledButton(
            onPressed: act == null
                ? null
                : () => act(TargetCountingRun.showAction),
            child: Text(copy.targetCountingShow),
          ),
        ],
      ),
      CountingPhase.shown when run.timed => _TimedGarden(
        key: ValueKey(run.round),
        run: run,
        hide: act == null ? null : () => act(TargetCountingRun.hideAction),
      ),
      CountingPhase.shown => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Garden(puzzle: puzzle),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: act == null
                ? null
                : () => act(TargetCountingRun.hideAction),
            child: Text(copy.targetCountingHide),
          ),
        ],
      ),
      CountingPhase.answer => _NumberEntry(run: run, act: act),
      CountingPhase.review => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(copy.targetCountingCorrect(puzzle.count)),
          if (!run.correct) Text(copy.targetCountingPicked(run.typed)),
          const SizedBox(height: 8),
          _Garden(puzzle: puzzle, highlight: true),
          const SizedBox(height: 9),
          Text(copy.targetCountingBreakdown(_parts(puzzle), puzzle.count)),
        ],
      ),
    },
  ];
}

class _Garden extends StatelessWidget {
  const _Garden({required this.puzzle, this.highlight = false});

  final CountingScene puzzle;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final columns = puzzle.tier.columns;
    final rows = puzzle.tier.rows;
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 400),
        child: AspectRatio(
          aspectRatio: columns / rows,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: colors.surfaceContainerLow,
              border: Border.all(color: colors.outlineVariant),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                for (var row = 0; row < rows; row++)
                  Expanded(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (var column = 0; column < columns; column++)
                          Expanded(
                            child: _patch(
                              context,
                              copy,
                              row * columns + column,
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
    );
  }

  Widget _patch(BuildContext context, AppLocalizations copy, int index) {
    final colors = Theme.of(context).colorScheme;
    final tile = puzzle.scene[index];
    final correct = highlight && tile.item == puzzle.target;
    final label = copy.targetCountingPatch(index + 1, _contents(copy, tile));
    return Semantics(
      container: true,
      excludeSemantics: true,
      label: label,
      child: Padding(
        padding: const EdgeInsets.all(1.5),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: correct
                ? colors.primaryContainer
                : colors.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(7),
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              Center(child: GardenSceneIcon(tile)),
              if (correct)
                PositionedDirectional(
                  top: 3,
                  end: 3,
                  child: Icon(
                    CandyIcons.check,
                    size: 15,
                    color: colors.onPrimaryContainer,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TimedGarden extends StatefulWidget {
  const _TimedGarden({
    required super.key,
    required this.run,
    required this.hide,
  });

  final TargetCountingRun run;
  final VoidCallback? hide;

  @override
  State<_TimedGarden> createState() => _TimedGardenState();
}

class _TimedGardenState extends State<_TimedGarden>
    with SingleTickerProviderStateMixin {
  late final _meter = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: widget.run.puzzle.tier.exposureMs),
    value: 1 - widget.run.remainingMs / widget.run.puzzle.tier.exposureMs,
    animationBehavior: AnimationBehavior.preserve,
  );
  var _sent = false;

  @override
  void initState() {
    super.initState();
    _meter.addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted) {
        setState(() {});
        _hideAfterFrame();
      }
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (_meter.isCompleted) {
        _hideAfterFrame();
      } else {
        _meter.forward();
      }
    });
  }

  @override
  void didUpdateWidget(covariant _TimedGarden oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_meter.isCompleted && widget.hide != null) _hideAfterFrame();
  }

  void _hideAfterFrame() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (!mounted || _sent) return;
    final hide = widget.hide;
    if (hide == null) return;
    _sent = true;
    hide();
  });

  @override
  void dispose() {
    _meter.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      ExcludeSemantics(
        child: AnimatedBuilder(
          animation: _meter,
          builder: (context, _) =>
              LinearProgressIndicator(value: 1 - _meter.value),
        ),
      ),
      const SizedBox(height: 8),
      if (!_meter.isCompleted) _Garden(puzzle: widget.run.puzzle),
    ],
  );
}

class _NumberEntry extends StatelessWidget {
  const _NumberEntry({required this.run, required this.act});

  final TargetCountingRun run;
  final ValueChanged<String>? act;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    VoidCallback? dispatch(String command) =>
        act != null && run.canApply(command) ? () => act!(command) : null;
    final shortcuts = <ShortcutActivator, VoidCallback>{
      for (var digit = 0; digit < 10; digit++)
        if (dispatch('$digit') case final handler?) ...{
          SingleActivator(_digits[digit]): handler,
          SingleActivator(_keypad[digit]): handler,
        },
      const SingleActivator(LogicalKeyboardKey.backspace): ?dispatch(
        TargetCountingRun.deleteAction,
      ),
      if (dispatch(TargetCountingRun.submitAction) case final submit?) ...{
        const SingleActivator(LogicalKeyboardKey.enter): submit,
        const SingleActivator(LogicalKeyboardKey.numpadEnter): submit,
      },
    };
    return CallbackShortcuts(
      bindings: shortcuts,
      child: Focus(
        autofocus: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                color: colors.primaryContainer,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Padding(
                padding: const EdgeInsets.all(11),
                child: Semantics(
                  liveRegion: true,
                  child: Text(
                    run.typed.isEmpty
                        ? copy.targetCountingEnter
                        : copy.targetCountingDraft(run.typed),
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: colors.onPrimaryContainer,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 9),
            Wrap(
              spacing: 7,
              runSpacing: 5,
              children: [
                for (var digit = 0; digit < 10; digit++)
                  OutlinedButton(
                    onPressed: dispatch('$digit'),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(55, 50),
                    ),
                    child: Text('$digit'),
                  ),
                TextButton(
                  onPressed: dispatch(TargetCountingRun.deleteAction),
                  child: Text(copy.targetCountingDelete),
                ),
              ],
            ),
            const SizedBox(height: 8),
            FilledButton(
              onPressed: dispatch(TargetCountingRun.submitAction),
              child: Text(copy.targetCountingCheck),
            ),
          ],
        ),
      ),
    );
  }
}

const _digits = [
  LogicalKeyboardKey.digit0,
  LogicalKeyboardKey.digit1,
  LogicalKeyboardKey.digit2,
  LogicalKeyboardKey.digit3,
  LogicalKeyboardKey.digit4,
  LogicalKeyboardKey.digit5,
  LogicalKeyboardKey.digit6,
  LogicalKeyboardKey.digit7,
  LogicalKeyboardKey.digit8,
  LogicalKeyboardKey.digit9,
];

const _keypad = [
  LogicalKeyboardKey.numpad0,
  LogicalKeyboardKey.numpad1,
  LogicalKeyboardKey.numpad2,
  LogicalKeyboardKey.numpad3,
  LogicalKeyboardKey.numpad4,
  LogicalKeyboardKey.numpad5,
  LogicalKeyboardKey.numpad6,
  LogicalKeyboardKey.numpad7,
  LogicalKeyboardKey.numpad8,
  LogicalKeyboardKey.numpad9,
];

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
