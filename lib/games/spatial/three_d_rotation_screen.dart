import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/buffered_round_input.dart';
import '../framework/choice_training_screen.dart';
import 'rotation_model_painter.dart';
import 'three_d_rotation_rules.dart';
import 'three_d_rotation_session.dart';

class ThreeDRotationScreen extends StatelessWidget {
  const ThreeDRotationScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final ThreeDRotationStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      ThreeDRotationRun,
      ThreeDRotationSession,
      ThreeDRotationConflict
    >(
      initialSeed: initialSeed,
      title: copy.threeDRotationTitle,
      introduction: copy.threeDRotationIntro,
      resultTitle: copy.threeDRotationResult,
      resultSummary: (copy, run) =>
          copy.threeDRotationSummary(run.totalCorrect, run.roundCount),
      tierDescription: (index) {
        final tier = ThreeDRotationTier.values[index];
        return copy.threeDRotationScope(
          tier.rounds,
          tier.cubes,
          tier.axes,
          tier.tolerance,
        );
      },
      practice: () => ThreeDRotationRun(ThreeDRotationDeck.practice()),
      buildBoard: (context, run, act) => [
        BufferedRoundInput(
          key: ValueKey(run.round),
          run: run,
          send: act,
          builder: (context, submit) =>
              _RotationBoard(run: run, submit: submit),
        ),
      ],
      actions: (
        active: store.activeThreeDRotation,
        latest: store.latestThreeDRotation,
        start: (seed, tier) => store.startThreeDRotation(
          seed: seed,
          tier: ThreeDRotationTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveThreeDRotation(session, action, activeMs: elapsed),
        saveTime: store.saveThreeDRotationTime,
        discard: store.discardThreeDRotation,
      ),
    );
  }
}

class _RotationBoard extends StatelessWidget {
  const _RotationBoard({required this.run, required this.submit});

  final ThreeDRotationRun run;
  final ValueChanged<String> submit;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final puzzle = run.puzzle;
    VoidCallback? perform(String action) =>
        run.canApply(action) ? () => submit(action) : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ChoiceHeading(
          !run.reviewing
              ? copy.threeDRotationPrompt
              : run.correct
              ? copy.threeDRotationMatched
              : copy.threeDRotationMismatch,
        ),
        const SizedBox(height: 8),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _Model(
                puzzle: puzzle,
                orientation: puzzle.target,
                title: copy.threeDRotationTarget,
                background: colors.surfaceContainerLow,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _Model(
                puzzle: puzzle,
                orientation: run.orientation,
                title: copy.threeDRotationCurrent,
                background: colors.surfaceContainerHighest,
                onDrag: run.reviewing
                    ? null
                    : (x, y) => submit(ThreeDRotationRun.dragAction(x, y)),
              ),
            ),
          ],
        ),
        if (run.reviewing) ...[
          const SizedBox(height: 12),
          Text(
            copy.threeDRotationReview(
              NumberFormat(
                '0.0#',
                copy.localeName,
              ).format(puzzle.error(run.orientation)),
              puzzle.tier.tolerance,
            ),
          ),
        ] else ...[
          const SizedBox(height: 8),
          Text(
            puzzle.tier.axes == 1
                ? copy.threeDRotationDragSingle
                : copy.threeDRotationDragMultiple,
          ),
          const SizedBox(height: 8),
          for (final axis in RotationAxis.values.take(puzzle.tier.axes))
            Padding(
              padding: const EdgeInsets.only(bottom: 5),
              child: _AxisTurns(axis, perform),
            ),
          Wrap(
            runSpacing: 5,
            spacing: 6,
            children: [
              TextButton(
                onPressed: perform(ThreeDRotationRun.undoAction),
                child: Text(copy.threeDRotationUndo),
              ),
              TextButton(
                onPressed: perform(ThreeDRotationRun.snapAction),
                child: Text(copy.threeDRotationSnap),
              ),
              TextButton(
                onPressed: perform(ThreeDRotationRun.resetAction),
                child: Text(copy.threeDRotationReset),
              ),
            ],
          ),
          const SizedBox(height: 4),
          FilledButton(
            onPressed: perform(ThreeDRotationRun.checkAction),
            child: Text(copy.threeDRotationCheck),
          ),
        ],
      ],
    );
  }
}

class _AxisTurns extends StatelessWidget {
  const _AxisTurns(this.axis, this.perform);

  final RotationAxis axis;
  final VoidCallback? Function(String) perform;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final name = switch (axis) {
      RotationAxis.x => copy.threeDRotationAxisX,
      RotationAxis.y => copy.threeDRotationAxisY,
      RotationAxis.z => copy.threeDRotationAxisZ,
    };
    return Wrap(
      spacing: 6,
      runSpacing: 4,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        SizedBox(
          width: 104,
          child: Text(name, style: Theme.of(context).textTheme.labelLarge),
        ),
        for (final positive in [false, true])
          OutlinedButton(
            onPressed: perform(
              ThreeDRotationRun.turnAction(axis, positive: positive),
            ),
            child: Semantics(
              excludeSemantics: true,
              label: copy.threeDRotationTurn(
                axis.name.toUpperCase(),
                positive ? 90 : -90,
              ),
              child: Text(positive ? '+90°' : '−90°'),
            ),
          ),
      ],
    );
  }
}

class _Model extends StatefulWidget {
  const _Model({
    required this.puzzle,
    required this.orientation,
    required this.title,
    required this.background,
    this.onDrag,
  });
  final ThreeDRotationPuzzle puzzle;
  final SpatialRotation orientation;
  final String title;
  final Color background;
  final void Function(int x, int y)? onDrag;

  @override
  State<_Model> createState() => _ModelState();
}

class _ModelState extends State<_Model> {
  Offset? _delta;

  (int, int) _steps(Offset distance) {
    int steps(double pixels) => (pixels / 2.6).round().clamp(
      -ThreeDRotationRun.gestureLimit,
      ThreeDRotationRun.gestureLimit,
    );
    return (
      steps(distance.dy),
      widget.puzzle.tier.axes == 1 ? 0 : steps(distance.dx),
    );
  }

  void _commit() {
    final distance = _delta;
    if (distance == null) return;
    final (x, y) = _steps(distance);
    setState(() => _delta = null);
    if (x != 0 || y != 0) widget.onDrag?.call(x, y);
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final copy = AppLocalizations.of(context);
    final delta = _delta;
    final (x, y) = delta == null ? (0, 0) : _steps(delta);
    final shown = delta == null
        ? widget.orientation
        : ThreeDRotationRun.drag(widget.orientation, x, y);
    final positions = widget.puzzle.cells
        .map((cell) {
          final (x, y, z) = widget.orientation.transform((
            cell.$1.toDouble(),
            cell.$2.toDouble(),
            cell.$3.toDouble(),
          ));
          String number(double value) =>
              (value.abs() < 0.05 ? 0.0 : value).toStringAsFixed(1);
          return '(${number(x)}, ${number(y)}, ${number(z)})';
        })
        .join(' · ');
    final model = MouseRegion(
      cursor: widget.onDrag == null
          ? SystemMouseCursors.basic
          : delta == null
          ? SystemMouseCursors.grab
          : SystemMouseCursors.grabbing,
      child: GestureDetector(
        excludeFromSemantics: true,
        behavior: HitTestBehavior.opaque,
        onPanStart: widget.onDrag == null
            ? null
            : (_) => setState(() => _delta = Offset.zero),
        onPanUpdate: widget.onDrag == null
            ? null
            : (event) => setState(
                () => _delta = (_delta ?? Offset.zero) + event.delta,
              ),
        onPanEnd: widget.onDrag == null ? null : (_) => _commit(),
        onPanCancel: widget.onDrag == null
            ? null
            : () => setState(() => _delta = null),
        child: LayoutBuilder(
          builder: (context, limits) => SizedBox(
            height: limits.maxWidth >= 180 ? 176 : 144,
            width: double.infinity,
            child: RepaintBoundary(
              child: CustomPaint(
                painter: RotationModelPainter(widget.puzzle, shown, colors),
              ),
            ),
          ),
        ),
      ),
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        color: widget.background,
        border: Border.all(color: colors.outlineVariant),
        borderRadius: BorderRadius.circular(13),
      ),
      child: Padding(
        padding: const EdgeInsets.all(6),
        child: Semantics(
          image: true,
          label: copy.threeDRotationModel(widget.title, positions),
          excludeSemantics: true,
          child: Column(
            children: [
              Text(widget.title, textAlign: TextAlign.center),
              model,
            ],
          ),
        ),
      ),
    );
  }
}
