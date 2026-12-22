import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import '../framework/play/play.dart';
import '../problem_solving/machine_round.dart';
import 'block_board.dart';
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
      playRound: _play,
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

PlayRound _play(
  BuildContext context,
  ThreeDRotationRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final puzzle = run.puzzle;
  final axes = puzzle.tier.axes;
  final face = PlayTheme.of(context).face(run.round);
  return machineRound(
    context,
    run: run,
    act: act,
    prompt: copy.threeDRotationPrompt,
    solved: copy.threeDRotationMatched,
    failed: copy.threeDRotationMismatch,
    note: run.reviewing
        ? copy.threeDRotationReview(
            NumberFormat(
              '0.0#',
              copy.localeName,
            ).format(puzzle.error(run.orientation)),
            puzzle.tier.tolerance,
          )
        : axes == 1
        ? copy.threeDRotationDragSingle
        : copy.threeDRotationDragMultiple,
    noteLines: 2,
    check: (copy.threeDRotationCheck, ThreeDRotationRun.checkAction),
    minBoard: 134 + (axes + 1) * 58,
    hold: 1800,
    board: (send, press) => LayoutBuilder(
      builder: (context, box) {
        final models = Row(
          spacing: 10,
          children: [
            Expanded(
              child: _Model(
                puzzle: puzzle,
                orientation: puzzle.target,
                title: copy.threeDRotationTarget,
                face: face,
              ),
            ),
            Expanded(
              child: _Model(
                puzzle: puzzle,
                orientation: run.orientation,
                title: copy.threeDRotationCurrent,
                face: face,
                verdict: run.reviewing ? run.correct : null,
                onDrag: run.reviewing
                    ? null
                    : (x, y) {
                        final action = ThreeDRotationRun.dragAction(x, y);
                        final can = run.canApply(action);
                        if (can) send(action);
                        return can;
                      },
              ),
            ),
          ],
        );
        final turns = Column(
          spacing: 8,
          children: [
            for (final axis in RotationAxis.values.take(axes))
              Flexible(child: SizedBox(height: 54, child: _Turns(axis, press))),
            Flexible(
              child: SizedBox(
                height: 54,
                child: PlayPad(
                  size: 15,
                  face: PlayTone.plain,
                  direction: Directionality.of(context),
                  rows: [
                    [
                      for (final (text, action) in [
                        (copy.threeDRotationUndo, ThreeDRotationRun.undoAction),
                        (copy.threeDRotationSnap, ThreeDRotationRun.snapAction),
                        (
                          copy.threeDRotationReset,
                          ThreeDRotationRun.resetAction,
                        ),
                      ])
                        PadKey(text: text, onTap: press(action)),
                    ],
                  ],
                ),
              ),
            ),
          ],
        );
        return PlayFrame.sideways(context)
            ? Row(
                spacing: 14,
                children: [
                  Expanded(flex: 3, child: models),
                  Expanded(flex: 2, child: Center(child: turns)),
                ],
              )
            : Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Flexible(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        maxHeight: box.maxWidth.clamp(0, 760) / 2 * 1.35,
                      ),
                      child: models,
                    ),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(height: axes * 62 + 54, child: turns),
                ],
              );
      },
    ),
  );
}

/// Quarter turns round one axis, with an arrow the way each goes.
class _Turns extends StatelessWidget {
  const _Turns(this.axis, this.press);

  final RotationAxis axis;
  final MachinePress press;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final (name, back, on) = switch (axis) {
      RotationAxis.x => (
        copy.threeDRotationAxisX,
        Icons.arrow_upward_rounded,
        Icons.arrow_downward_rounded,
      ),
      RotationAxis.y => (
        copy.threeDRotationAxisY,
        Icons.arrow_back_rounded,
        Icons.arrow_forward_rounded,
      ),
      RotationAxis.z => (
        copy.threeDRotationAxisZ,
        Icons.rotate_right_rounded,
        Icons.rotate_left_rounded,
      ),
    };
    return Row(
      spacing: 10,
      children: [
        Expanded(
          flex: 3,
          child: PieceText(
            name,
            color: PlayTheme.of(context).ink,
            size: 17,
            align: TextAlign.start,
          ),
        ),
        Expanded(
          flex: 6,
          child: PlayPad(
            most: 360,
            rows: [
              [
                for (final positive in [false, true])
                  PadKey(
                    label: copy.threeDRotationTurn(
                      axis.name.toUpperCase(),
                      positive ? 90 : -90,
                    ),
                    tapKey: actionKey(
                      ThreeDRotationRun.turnAction(axis, positive: positive),
                    ),
                    onTap: press(
                      ThreeDRotationRun.turnAction(axis, positive: positive),
                    ),
                    child: (ink) => FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        spacing: 4,
                        children: [
                          Icon(positive ? on : back, color: ink, size: 26),
                          Text(
                            positive ? '+90°' : '−90°',
                            style: playText(
                              context,
                              19,
                              display: true,
                              color: ink,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ],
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
    required this.face,
    this.verdict,
    this.onDrag,
  });

  final ThreeDRotationPuzzle puzzle;
  final SpatialRotation orientation;
  final String title;
  final Color face;
  final bool? verdict;

  /// False where the turn is not taken.
  final bool Function(int x, int y)? onDrag;

  @override
  State<_Model> createState() => _ModelState();
}

/// While a finger turns the model, only its drawing is painted again.
class _ModelState extends State<_Model> {
  final _delta = ValueNotifier<Offset?>(null);

  @override
  void dispose() {
    _delta.dispose();
    super.dispose();
  }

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
    final distance = _delta.value;
    if (distance == null) return;
    final (x, y) = _steps(distance);
    // The turn stays in sight until the game has taken it.
    final taken = (x != 0 || y != 0) && (widget.onDrag?.call(x, y) ?? false);
    if (!taken) _delta.value = null;
  }

  @override
  void didUpdateWidget(_Model old) {
    super.didUpdateWidget(old);
    if (old.orientation.distance(widget.orientation) > .00001) {
      _delta.value = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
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
    final well = ModelWell(
      title: widget.title,
      label: copy.threeDRotationModel(widget.title, positions),
      verdict: widget.verdict,
      child: RepaintBoundary(
        child: ValueListenableBuilder(
          valueListenable: _delta,
          builder: (context, delta, _) {
            final (x, y) = delta == null ? (0, 0) : _steps(delta);
            return CustomPaint(
              painter: RotationModelPainter(
                widget.puzzle,
                delta == null
                    ? widget.orientation
                    : ThreeDRotationRun.drag(widget.orientation, x, y),
                widget.face,
              ),
            );
          },
        ),
      ),
    );
    if (widget.onDrag == null) return well;
    return MouseRegion(
      cursor: SystemMouseCursors.grab,
      child: RawGestureDetector(
        excludeFromSemantics: true,
        behavior: HitTestBehavior.opaque,
        // The model takes the finger at once, so the page never scrolls away
        // under a turn.
        gestures: {
          EagerGestureRecognizer:
              GestureRecognizerFactoryWithHandlers<EagerGestureRecognizer>(
                EagerGestureRecognizer.new,
                (_) {},
              ),
        },
        child: Listener(
          onPointerDown: (_) => _delta.value = Offset.zero,
          onPointerMove: (event) =>
              _delta.value = (_delta.value ?? Offset.zero) + event.delta,
          onPointerUp: (_) => _commit(),
          onPointerCancel: (_) => _delta.value = null,
          child: well,
        ),
      ),
    );
  }
}
