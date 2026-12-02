import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import 'dual_memory_rules.dart';
import 'n_back_rules.dart';
import 'n_back_session.dart';

class NBackScreen extends StatelessWidget {
  const NBackScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final NBackStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<NBackRun, NBackSession, NBackConflict>(
      initialSeed: initialSeed,
      title: copy.nBackTitle,
      introduction: copy.nBackIntro,
      resultTitle: copy.nBackResult,
      resultSummary: (copy, run) => copy.nBackDecisionScore(
        run.deck.channels
            .map(run.score)
            .fold(0, (total, score) => total + score.matched + score.rejected),
        (run.deck.cues.length - run.deck.n) * run.deck.channels.length,
      ),
      tierDescription: (index) {
        final tier = NBackTier.values[index];
        return copy.nBackScope(
          tier.n,
          tier.trials,
          tier.dual ? copy.nBackDual : copy.nBackSingle,
        );
      },
      practice: () => NBackRun(const NBackDeck.practice()),
      buildBoard: _board,
      showRoundProgress: false,
      actions: (
        active: store.activeNBack,
        latest: store.latestNBack,
        start: (seed, tier) =>
            store.startNBack(seed: seed, tier: NBackTier.values[tier]),
        save: (session, action, elapsed) =>
            store.saveNBack(session, action, activeMs: elapsed),
        saveTime: store.saveNBackTime,
        discard: store.discardNBack,
      ),
    );
  }
}

List<Widget> _board(
  BuildContext context,
  NBackRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  if (!run.complete) {
    return [_PacedCue(key: ValueKey(run.index), run: run, act: act)];
  }
  return [
    ChoiceHeading(copy.nBackReview),
    const SizedBox(height: 8),
    Text(copy.nBackScoreDescription),
    const SizedBox(height: 12),
    for (final channel in run.deck.channels)
      _ChannelReview(title: _channel(copy, channel), score: run.score(channel)),
  ];
}

class _PacedCue extends StatefulWidget {
  const _PacedCue({super.key, required this.run, required this.act});

  final NBackRun run;
  final ValueChanged<String>? act;

  @override
  State<_PacedCue> createState() => _PacedCueState();
}

class _PacedCueState extends State<_PacedCue> {
  Timer? _timer;
  bool _expired = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _timer = Timer(widget.run.deck.interval, () {
        setState(() => _expired = true);
        widget.act?.call(NBackRun.timeoutAction);
      });
    });
  }

  @override
  void didUpdateWidget(_PacedCue oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_expired && oldWidget.act == null && widget.act != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _expired) widget.act?.call(NBackRun.timeoutAction);
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final run = widget.run;
    final delay = run.deck.n;
    final trial = run.index - delay + 1;
    if (_expired) return Text(copy.nBackMoving);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ChoiceHeading(
          run.warmingUp
              ? copy.nBackWarmup(run.index + 1, delay)
              : copy.nBackTrial(trial, run.deck.cues.length - delay),
        ),
        const SizedBox(height: 8),
        Text(run.warmingUp ? copy.nBackObserve : copy.nBackCompare(delay)),
        const SizedBox(height: 12),
        if (!MediaQuery.disableAnimationsOf(context)) ...[
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 1, end: 0),
            duration: run.deck.interval,
            builder: (context, remaining, _) => ExcludeSemantics(
              child: LinearProgressIndicator(value: remaining),
            ),
          ),
          const SizedBox(height: 14),
        ],
        _Stimulus(cue: run.cue, dual: run.deck.dual),
        if (!run.warmingUp) ...[
          const SizedBox(height: 14),
          for (final channel in run.deck.channels)
            _ResponseRow(run: run, channel: channel, act: widget.act),
        ],
      ],
    );
  }
}

class _Stimulus extends StatelessWidget {
  const _Stimulus({required this.cue, required this.dual});

  final NBackCue cue;
  final bool dual;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final shape = switch (cue.shape) {
      DualMemoryShape.circle => copy.dualMemoryCircle,
      DualMemoryShape.square => copy.dualMemorySquare,
      DualMemoryShape.triangle => copy.dualMemoryTriangle,
      DualMemoryShape.diamond => copy.dualMemoryDiamond,
      DualMemoryShape.star => copy.dualMemoryStar,
      DualMemoryShape.hexagon => copy.dualMemoryHexagon,
    };
    final position = switch (cue.position) {
      NBackPosition.upperLeft => copy.nBackUpperLeft,
      NBackPosition.upperRight => copy.nBackUpperRight,
      NBackPosition.lowerLeft => copy.nBackLowerLeft,
      NBackPosition.lowerRight => copy.nBackLowerRight,
    };
    final label = dual
        ? copy.nBackCueAt(shape, position)
        : copy.nBackCueShape(shape);
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: Semantics(
        container: true,
        liveRegion: true,
        label: label,
        excludeSemantics: true,
        child: SizedBox.square(
          dimension: dual ? 188 : 126,
          child: dual
              ? GridView.count(
                  padding: EdgeInsets.zero,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisCount: 2,
                  mainAxisSpacing: 6,
                  crossAxisSpacing: 6,
                  children: [
                    for (final slot in NBackPosition.values)
                      _CueWell(shape: slot == cue.position ? cue.shape : null),
                  ],
                )
              : ColoredBox(
                  color: colors.surface,
                  child: _CueWell(shape: cue.shape),
                ),
        ),
      ),
    );
  }
}

class _CueWell extends StatelessWidget {
  const _CueWell({this.shape});

  final DualMemoryShape? shape;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final icon = switch (shape) {
      DualMemoryShape.circle => Icons.circle_outlined,
      DualMemoryShape.square ||
      DualMemoryShape.diamond => Icons.crop_square_rounded,
      DualMemoryShape.triangle => Icons.change_history_rounded,
      DualMemoryShape.star => Icons.star_border_rounded,
      DualMemoryShape.hexagon => Icons.hexagon_outlined,
      null => null,
    };
    return DecoratedBox(
      decoration: BoxDecoration(
        color: icon == null
            ? colors.surfaceContainerLow
            : colors.primaryContainer,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Center(
        child: shape == DualMemoryShape.diamond
            ? Transform.rotate(
                angle: math.pi / 4,
                child: Icon(icon, size: 38, color: colors.onPrimaryContainer),
              )
            : Icon(icon, size: 44, color: colors.onPrimaryContainer),
      ),
    );
  }
}

class _ResponseRow extends StatelessWidget {
  const _ResponseRow({
    required this.run,
    required this.channel,
    required this.act,
  });

  final NBackRun run;
  final NBackChannel channel;
  final ValueChanged<String>? act;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final label = _channel(copy, channel);
    final picked = run.answer(channel);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: theme.textTheme.titleSmall),
          const SizedBox(height: 4),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              for (final match in [true, false])
                OutlinedButton(
                  onPressed: act == null || picked != null
                      ? null
                      : () => act!(NBackRun.respond(channel, match)),
                  child: Semantics(
                    excludeSemantics: true,
                    label: match
                        ? copy.nBackSameNamed(label)
                        : copy.nBackDifferentNamed(label),
                    child: Text(match ? copy.nBackSame : copy.nBackDifferent),
                  ),
                ),
            ],
          ),
          if (picked != null)
            Text(
              picked ? copy.nBackSameSaved : copy.nBackDifferentSaved,
              style: theme.textTheme.bodySmall,
            ),
        ],
      ),
    );
  }
}

class _ChannelReview extends StatelessWidget {
  const _ChannelReview({required this.title, required this.score});

  final String title;
  final NBackChannelScore score;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(title, style: theme.textTheme.titleMedium),
            const SizedBox(height: 6),
            Text(copy.nBackMatches(score.matched, score.matches)),
            Text(copy.nBackNonMatches(score.rejected, score.nonMatches)),
            Text(copy.nBackMissed(score.missed)),
          ],
        ),
      ),
    );
  }
}

String _channel(AppLocalizations copy, NBackChannel channel) =>
    channel == NBackChannel.shape ? copy.nBackShape : copy.nBackPosition;
