import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import '../framework/timed_exposure.dart';
import 'signal_watch_rules.dart';
import 'signal_watch_session.dart';

class SignalWatchScreen extends StatefulWidget {
  const SignalWatchScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final SignalWatchStore store;

  @override
  State<SignalWatchScreen> createState() => _SignalWatchScreenState();
}

class _SignalWatchScreenState extends State<SignalWatchScreen> {
  var _mode = SignalWatchMode.stepped;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final store = widget.store;
    return ChoiceTrainingScreen<
      SignalWatchRun,
      SignalWatchSession,
      SignalWatchConflict
    >(
      initialSeed: widget.initialSeed,
      title: copy.signalWatchTitle,
      introduction: copy.signalWatchIntro,
      resultTitle: copy.signalWatchResult,
      resultSummary: (copy, run) =>
          copy.signalWatchSummary(run.detections, run.misses, run.falseAlarms),
      tierDescription: (index) {
        final tier = SignalWatchTier.values[index];
        return copy.signalWatchScope(tier.blocks, tier.length);
      },
      setupExtra: _modePicker,
      practice: () =>
          SignalWatchRun(SignalWatchDeck.practice(), SignalWatchMode.stepped),
      buildBoard: _board,
      advanceLabel: (copy, _) => copy.signalWatchNextBlock,
      showRoundProgress: false,
      actions: (
        active: store.activeSignalWatch,
        latest: store.latestSignalWatch,
        start: (seed, tier) => store.startSignalWatch(
          seed: seed,
          tier: SignalWatchTier.values[tier],
          mode: _mode,
        ),
        save: (session, action, elapsed) =>
            store.saveSignalWatch(session, action, activeMs: elapsed),
        saveTime: store.saveSignalWatchTime,
        discard: store.discardSignalWatch,
      ),
    );
  }

  Widget _modePicker(BuildContext context, bool locked) {
    final copy = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ChoiceHeading(copy.signalWatchPace),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final mode in SignalWatchMode.values)
              ChoiceChip(
                selected: _mode == mode,
                label: Text(
                  mode == SignalWatchMode.stepped
                      ? copy.signalWatchStepped
                      : copy.signalWatchTimed,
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
  SignalWatchRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final colors = Theme.of(context).colorScheme;
  return [
    ChoiceHeading(copy.signalWatchBlock(run.round + 1, run.roundCount)),
    const SizedBox(height: 9),
    if (run.reviewing)
      _Review(run: run)
    else ...[
      _Beacon(mark: SignalMark.doubleBeacon, reference: true),
      const SizedBox(height: 12),
      if (run.showing)
        if (run.timed)
          TimedExposure(
            key: ValueKey((run.cueIndex, run.marked)),
            duration: Duration(milliseconds: run.remainingMs),
            visible: _LiveCue(run: run, act: act),
            concealed: SizedBox(
              height: 90,
              child: ColoredBox(color: colors.surfaceContainerLow),
            ),
            hide: act == null ? null : () => act(SignalWatchRun.endCueAction),
          )
        else
          _LiveCue(run: run, act: act)
      else ...[
        Text(run.timed ? copy.signalWatchTimedHelp : copy.signalWatchStepHelp),
        const SizedBox(height: 9),
        FilledButton(
          onPressed: act == null ? null : () => act(SignalWatchRun.showAction),
          child: Text(copy.signalWatchStart),
        ),
      ],
    ],
  ];
}

class _LiveCue extends StatelessWidget {
  const _LiveCue({required this.run, required this.act});

  final SignalWatchRun run;
  final ValueChanged<String>? act;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final mark = act == null || run.marked
        ? null
        : () => act!(SignalWatchRun.markAction);
    final advance = act == null
        ? null
        : () => act!(SignalWatchRun.endCueAction);
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.keyD): ?mark,
        if (!run.timed)
          const SingleActivator(LogicalKeyboardKey.keyN): ?advance,
      },
      child: Focus(
        autofocus: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(copy.signalWatchPosition(run.cueIndex + 1, run.stream.length)),
            const SizedBox(height: 6),
            _Beacon(mark: run.cue.mark),
            const SizedBox(height: 10),
            FilledButton(
              onPressed: mark,
              child: Text(
                run.marked ? copy.signalWatchMarked : copy.signalWatchMark,
              ),
            ),
            if (!run.timed)
              OutlinedButton(
                onPressed: advance,
                child: Text(copy.signalWatchNextCue),
              ),
          ],
        ),
      ),
    );
  }
}

class _Beacon extends StatelessWidget {
  const _Beacon({required this.mark, this.reference = false});

  final SignalMark mark;
  final bool reference;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final name = _name(copy, mark);
    final label = reference
        ? copy.signalWatchTarget(name)
        : copy.signalWatchCue(name);
    return Semantics(
      container: true,
      excludeSemantics: true,
      label: label,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: reference
              ? colors.primaryContainer
              : colors.surfaceContainerLow,
          border: Border.all(
            color: reference ? colors.primary : colors.outlineVariant,
          ),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          child: Row(
            children: [
              SizedBox(
                width: reference ? 62 : 85,
                height: reference ? 44 : 64,
                child: CustomPaint(
                  painter: _MarkPainter(
                    mark,
                    reference ? colors.onPrimaryContainer : colors.onSurface,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: reference
                        ? colors.onPrimaryContainer
                        : colors.onSurface,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MarkPainter extends CustomPainter {
  const _MarkPainter(this.mark, this.color);

  final SignalMark mark;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    const origin = Offset.zero;
    canvas.translate(size.width / 2, size.height / 2);
    final scale = size.height / 54;
    canvas.scale(scale);
    final stroke = Paint()
      ..color = color
      ..strokeWidth = 2.5
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    final fill = Paint()..color = color;
    switch (mark) {
      case SignalMark.doubleBeacon || SignalMark.singleBeacon:
        final triangle = Path()
          ..moveTo(0, -18)
          ..lineTo(21, 16)
          ..lineTo(-21, 16)
          ..close();
        canvas.drawPath(triangle, stroke);
        if (mark == SignalMark.doubleBeacon) {
          canvas.drawCircle(const Offset(-4.5, 7), 2.25, fill);
          canvas.drawCircle(const Offset(4.5, 7), 2.25, fill);
        } else {
          canvas.drawCircle(const Offset(0, 7), 2.25, fill);
        }
      case SignalMark.twinDots:
        canvas.drawCircle(const Offset(-7, 0), 4, fill);
        canvas.drawCircle(const Offset(7, 0), 4, fill);
      case SignalMark.wave:
        final wave = Path()
          ..moveTo(-22, 3)
          ..lineTo(-12, 3)
          ..lineTo(-6, -9)
          ..lineTo(4, 12)
          ..lineTo(10, 3)
          ..lineTo(22, 3);
        canvas.drawPath(wave, stroke);
      case SignalMark.ring:
        canvas.drawCircle(origin, 12, stroke);
        canvas.drawCircle(origin, 2.5, fill);
      case SignalMark.bar:
        const rect = Rect.fromLTWH(-18, -5, 36, 10);
        canvas.drawRRect(
          RRect.fromRectAndRadius(rect, const Radius.circular(2)),
          stroke,
        );
    }
  }

  @override
  bool shouldRepaint(_MarkPainter oldDelegate) =>
      oldDelegate.mark != mark || oldDelegate.color != color;
}

class _Review extends StatelessWidget {
  const _Review({required this.run});

  final SignalWatchRun run;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final outcomes = run.outcomes;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          copy.signalWatchSummary(
            outcomes.where((item) => item == SignalOutcome.detected).length,
            outcomes.where((item) => item == SignalOutcome.missed).length,
            outcomes.where((item) => item == SignalOutcome.interference).length,
          ),
          style: theme.textTheme.titleMedium,
        ),
        const SizedBox(height: 9),
        for (final (index, item) in outcomes.indexed)
          if (_reviewLabel(copy, item) case final label?)
            Padding(
              padding: const EdgeInsets.only(bottom: 5),
              child: Text(
                copy.signalWatchReviewCue(
                  index + 1,
                  _name(copy, run.stream[index].mark),
                  label,
                ),
              ),
            ),
      ],
    );
  }
}

String? _reviewLabel(AppLocalizations copy, SignalOutcome outcome) =>
    switch (outcome) {
      SignalOutcome.detected => copy.signalWatchDetected,
      SignalOutcome.missed => copy.signalWatchMissed,
      SignalOutcome.interference => copy.signalWatchFalseAlarm,
      SignalOutcome.ignored => null,
    };

String _name(AppLocalizations copy, SignalMark mark) => switch (mark) {
  SignalMark.doubleBeacon => copy.signalWatchDouble,
  SignalMark.singleBeacon => copy.signalWatchSingle,
  SignalMark.twinDots => copy.signalWatchDots,
  SignalMark.wave => copy.signalWatchWave,
  SignalMark.ring => copy.signalWatchRing,
  SignalMark.bar => copy.signalWatchBar,
};
