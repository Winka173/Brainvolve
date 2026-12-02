import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import '../framework/timed_exposure.dart';
import 'ignore_noise_rules.dart';
import 'ignore_noise_session.dart';

class IgnoreNoiseScreen extends StatefulWidget {
  const IgnoreNoiseScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final IgnoreNoiseStore store;

  @override
  State<IgnoreNoiseScreen> createState() => _IgnoreNoiseScreenState();
}

class _IgnoreNoiseScreenState extends State<IgnoreNoiseScreen> {
  var _mode = IgnoreNoiseMode.untimed;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final store = widget.store;
    return ChoiceTrainingScreen<
      IgnoreNoiseRun,
      IgnoreNoiseSession,
      IgnoreNoiseConflict
    >(
      initialSeed: widget.initialSeed,
      title: copy.ignoreNoiseTitle,
      introduction: copy.ignoreNoiseIntro,
      resultTitle: copy.ignoreNoiseResult,
      resultSummary: (copy, run) => copy.ignoreNoiseSummary(
        run.alignedHits,
        run.roundCount ~/ 2,
        run.opposedHits,
        run.timeouts,
      ),
      tierDescription: (index) {
        final tier = IgnoreNoiseTier.values[index];
        return copy.ignoreNoiseScope(
          tier.rounds,
          tier.flankersPerSide * 2,
          tier.directions.length,
        );
      },
      setupExtra: _modePicker,
      practice: () =>
          IgnoreNoiseRun(IgnoreNoiseDeck.practice(), IgnoreNoiseMode.untimed),
      buildBoard: _board,
      actions: (
        active: store.activeIgnoreNoise,
        latest: store.latestIgnoreNoise,
        start: (seed, tier) => store.startIgnoreNoise(
          seed: seed,
          tier: IgnoreNoiseTier.values[tier],
          mode: _mode,
        ),
        save: (session, action, elapsed) =>
            store.saveIgnoreNoise(session, action, activeMs: elapsed),
        saveTime: store.saveIgnoreNoiseTime,
        discard: store.discardIgnoreNoise,
      ),
    );
  }

  Widget _modePicker(BuildContext context, bool locked) {
    final copy = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ChoiceHeading(copy.ignoreNoiseMode),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final mode in IgnoreNoiseMode.values)
              ChoiceChip(
                selected: _mode == mode,
                label: Text(
                  mode == IgnoreNoiseMode.untimed
                      ? copy.historySelfPaced
                      : copy.historyTimed,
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
  IgnoreNoiseRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final cue = run.cue;
  if (run.reviewing) {
    return [
      ChoiceHeading(copy.ignoreNoiseAnswer(_direction(copy, cue.target))),
      const SizedBox(height: 7),
      _Arrows(cue: cue),
      const SizedBox(height: 10),
      Text(cue.aligned ? copy.ignoreNoiseAligned : copy.ignoreNoiseOpposed),
      if (run.timedOut) Text(copy.ignoreNoiseTimeout),
      if (run.selected case final selected? when !run.correct)
        Text(copy.ignoreNoisePicked(_direction(copy, selected))),
    ];
  }
  if (run.showing) {
    final board = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Arrows(cue: cue),
        const SizedBox(height: 16),
        _DirectionButtons(directions: cue.tier.directions, act: act),
      ],
    );
    return [
      ChoiceHeading(copy.ignoreNoisePrompt),
      const SizedBox(height: 8),
      if (run.timed)
        TimedExposure(
          key: ValueKey(run.round),
          duration: Duration(milliseconds: run.remainingMs),
          visible: board,
          concealed: Text(copy.ignoreNoiseTimeout),
          hide: act == null ? null : () => act(IgnoreNoiseRun.timeoutAction),
        )
      else
        board,
    ];
  }
  return [
    ChoiceHeading(copy.ignoreNoisePrompt),
    const SizedBox(height: 8),
    Text(
      run.timed
          ? copy.ignoreNoiseWindow(cue.tier.windowMs / 1000)
          : copy.ignoreNoiseChooseHelp,
    ),
    const SizedBox(height: 12),
    FilledButton(
      onPressed: act == null ? null : () => act(IgnoreNoiseRun.showAction),
      child: Text(copy.ignoreNoiseShow),
    ),
  ];
}

class _Arrows extends StatelessWidget {
  const _Arrows({required this.cue});

  final NoiseCue cue;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final copy = AppLocalizations.of(context);
    final middle = cue.tier.flankersPerSide;
    final arrows = cue.arrows.toList(growable: false);
    return LayoutBuilder(
      builder: (context, constraints) {
        final side = (constraints.maxWidth / arrows.length).clamp(0.0, 56.0);
        return Center(
          child: Row(
            textDirection: TextDirection.ltr,
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var index = 0; index < arrows.length; index++)
                Semantics(
                  container: true,
                  excludeSemantics: true,
                  label: index == middle
                      ? copy.ignoreNoiseCenter(_direction(copy, arrows[index]))
                      : copy.ignoreNoiseFlanker(
                          index + 1,
                          _direction(copy, arrows[index]),
                        ),
                  child: SizedBox.square(
                    dimension: side,
                    child: index == middle
                        ? DecoratedBox(
                            decoration: BoxDecoration(
                              color: colors.primaryContainer,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: colors.primary,
                                width: 1.5,
                              ),
                            ),
                            child: Icon(
                              _arrow(arrows[index]),
                              size: side * 0.66,
                              color: colors.onPrimaryContainer,
                            ),
                          )
                        : Icon(
                            _arrow(arrows[index]),
                            size: side * (0.42 + cue.tier.flankerWeight * 0.25),
                            color: Color.lerp(
                              colors.onSurfaceVariant,
                              colors.onSurface,
                              cue.tier.flankerWeight,
                            ),
                          ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _DirectionButtons extends StatelessWidget {
  const _DirectionButtons({required this.directions, required this.act});

  final Iterable<NoiseDirection> directions;
  final ValueChanged<String>? act;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return CallbackShortcuts(
      bindings: {
        if (act case final answer?)
          for (final item in directions)
            SingleActivator(_key(item)): () => answer(item.action),
      },
      child: Focus(
        autofocus: true,
        child: Wrap(
          spacing: 8,
          runSpacing: 5,
          children: [
            for (final item in directions)
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(85, 50),
                ),
                onPressed: act == null ? null : () => act!(item.action),
                icon: Icon(_arrow(item)),
                label: Text(_direction(copy, item)),
              ),
          ],
        ),
      ),
    );
  }
}

IconData _arrow(NoiseDirection direction) => switch (direction) {
  NoiseDirection.left => Icons.arrow_back_rounded,
  NoiseDirection.up => Icons.arrow_upward_rounded,
  NoiseDirection.right => Icons.arrow_forward_rounded,
  NoiseDirection.down => Icons.arrow_downward_rounded,
};

LogicalKeyboardKey _key(NoiseDirection direction) => switch (direction) {
  NoiseDirection.left => LogicalKeyboardKey.arrowLeft,
  NoiseDirection.up => LogicalKeyboardKey.arrowUp,
  NoiseDirection.right => LogicalKeyboardKey.arrowRight,
  NoiseDirection.down => LogicalKeyboardKey.arrowDown,
};

String _direction(AppLocalizations copy, NoiseDirection direction) =>
    switch (direction) {
      NoiseDirection.left => copy.ignoreNoiseLeft,
      NoiseDirection.up => copy.ignoreNoiseUp,
      NoiseDirection.right => copy.ignoreNoiseRight,
      NoiseDirection.down => copy.ignoreNoiseDown,
    };
