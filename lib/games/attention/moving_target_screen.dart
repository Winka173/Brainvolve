import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/buffered_round_input.dart';
import '../framework/choice_training_screen.dart';
import '../framework/play/play.dart';
import '../problem_solving/machine_round.dart';
import 'moving_target_rules.dart';
import 'moving_target_session.dart';

class MovingTargetScreen extends StatefulWidget {
  const MovingTargetScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final MovingTargetStore store;

  @override
  State<MovingTargetScreen> createState() => _MovingTargetScreenState();
}

class _MovingTargetScreenState extends State<MovingTargetScreen> {
  MovingTargetMode? _chosenMode;

  MovingTargetMode get _mode =>
      _chosenMode ??
      (MediaQuery.disableAnimationsOf(context) ||
              MediaQuery.accessibleNavigationOf(context)
          ? MovingTargetMode.stepByStep
          : MovingTargetMode.motion);

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final store = widget.store;
    return ChoiceTrainingScreen<
      MovingTargetRun,
      MovingTargetSession,
      MovingTargetConflict
    >(
      initialSeed: widget.initialSeed,
      title: copy.movingTargetTitle,
      introduction: copy.movingTargetIntro,
      resultTitle: copy.movingTargetResult,
      resultSummary: (copy, run) => copy.movingTargetGrade(
        run.hits,
        run.roundCount * run.puzzle.marked.length,
      ),
      tierDescription: (index) {
        final tier = MovingTargetTier.values[index];
        return copy.movingTargetScope(
          tier.rounds,
          tier.targets,
          tier.rows * tier.columns,
        );
      },
      setupExtra: _modePicker,
      practice: () => MovingTargetRun(MovingTargetDeck.practice(), _mode),
      playRound: _play,
      actions: (
        active: store.activeMovingTarget,
        latest: store.latestMovingTarget,
        start: (seed, tier) => store.startMovingTarget(
          seed: seed,
          tier: MovingTargetTier.values[tier],
          mode: _mode,
        ),
        save: (session, action, elapsed) =>
            store.saveMovingTarget(session, action, activeMs: elapsed),
        saveTime: store.saveMovingTargetTime,
        discard: store.discardMovingTarget,
      ),
    );
  }

  Widget _modePicker(BuildContext context, bool locked) {
    final copy = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ChoiceHeading(copy.movingTargetMode),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final mode in MovingTargetMode.values)
              ChoiceChip(
                label: Text(
                  mode == MovingTargetMode.motion
                      ? copy.movingTargetMotion
                      : copy.movingTargetSteps,
                ),
                selected: _mode == mode,
                onSelected: locked
                    ? null
                    : (_) => setState(() => _chosenMode = mode),
              ),
          ],
        ),
      ],
    );
  }
}

PlayRound _play(
  BuildContext context,
  MovingTargetRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final puzzle = run.puzzle;
  final steps = run.mode == MovingTargetMode.stepByStep;
  final swapped = steps && run.segment > 0
      ? puzzle.swaps[run.segment - 1]
      : const <MovingSwap>[];
  final marked = PlayAsk(
    copy.movingTargetStudy,
    note: copy.movingTargetMarked(
      _locations(puzzle, puzzle.marked.toList()..sort()),
    ),
  );
  final choose = PlayAsk(
    copy.movingTargetChoose,
    note: copy.movingTargetSelected(run.picked.length, puzzle.marked.length),
  );
  final graded = PlayAsk(
    copy.movingTargetGrade(run.matches, puzzle.marked.length),
    note: copy.movingTargetAnswer(
      _locations(puzzle, puzzle.targetSlots.toList()..sort()),
    ),
  );
  final ask = switch (run.phase) {
    MovingTargetPhase.mark => marked,
    MovingTargetPhase.track when !steps => PlayAsk(copy.movingTargetTrack),
    MovingTargetPhase.track => PlayAsk(
      copy.movingTargetSwapHeading(run.segment, puzzle.swaps.length),
      note: run.segment == 0
          ? copy.movingTargetStepHelp
          : [
              for (final swap in swapped)
                copy.movingTargetSwapped(
                  _slot(puzzle, swap.first),
                  _slot(puzzle, swap.second),
                ),
            ].join('\n'),
    ),
    MovingTargetPhase.select => choose,
    MovingTargetPhase.review => graded,
  };
  final (text, action) = switch (run.phase) {
    MovingTargetPhase.mark => (
      copy.movingTargetStart,
      MovingTargetRun.startAction,
    ),
    MovingTargetPhase.track when steps && run.segment < puzzle.swaps.length => (
      copy.movingTargetNextSwap,
      MovingTargetRun.nextSwapAction,
    ),
    MovingTargetPhase.track => (
      copy.movingTargetChoose,
      MovingTargetRun.selectAction,
    ),
    _ => (copy.movingTargetCheck, MovingTargetRun.gradeAction),
  };
  // While things move there is nothing to press; the choice opens by itself
  // when they stop.
  final moving = run.phase == MovingTargetPhase.track && !steps;
  return PlayRound(
    ask: ask,
    asks: [
      marked,
      choose,
      graded,
      if (steps)
        PlayAsk(copy.movingTargetChoose, note: copy.movingTargetStepHelp),
    ],
    said: run.reviewing
        ? saidVerdict(context, run.correct, graded.title)
        : null,
    minBoard: puzzle.tier.rows * 62 + 16,
    hold: 1300,
    action: FilledButton(
      onPressed: act == null || moving || !run.canApply(action)
          ? null
          : () => act(action),
      child: Text(text, textAlign: TextAlign.center),
    ),
    board: BufferedRoundInput(
      key: ValueKey(run.round),
      run: run,
      send: act,
      builder: (context, queue) => _Field(
        run: run,
        swapped: run.phase == MovingTargetPhase.track ? swapped : const [],
        send: queue,
      ),
    ),
  );
}

/// The field through every step of a round. While the discs move, only their
/// layer is painted again.
class _Field extends StatefulWidget {
  const _Field({required this.run, required this.swapped, required this.send});

  final MovingTargetRun run;
  final List<MovingSwap> swapped;
  final ValueChanged<String> send;

  @override
  State<_Field> createState() => _FieldState();
}

class _FieldState extends State<_Field> with SingleTickerProviderStateMixin {
  late final MovingTargetPuzzle _puzzle = widget.run.puzzle;
  late final _motion =
      AnimationController(
        vsync: this,
        duration: Duration(
          milliseconds: _puzzle.swaps.length * _puzzle.tier.segmentMs,
        ),
        // The player chose to watch things move, so they do.
        animationBehavior: AnimationBehavior.preserve,
      )..addStatusListener((status) {
        if (status == AnimationStatus.completed) {
          widget.send(MovingTargetRun.selectAction);
        }
      });

  bool get _moves =>
      widget.run.mode == MovingTargetMode.motion &&
      widget.run.phase == MovingTargetPhase.track;

  @override
  void initState() {
    super.initState();
    if (_moves) _motion.forward();
  }

  @override
  void didUpdateWidget(_Field old) {
    super.didUpdateWidget(old);
    if (_moves && _motion.isDismissed) _motion.forward();
  }

  @override
  void dispose() {
    _motion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final run = widget.run;
    final tier = _puzzle.tier;
    final open = run.phase == MovingTargetPhase.select;
    final settled = open || run.reviewing;
    final named = run.mode == MovingTargetMode.stepByStep || settled;
    return LayoutBuilder(
      builder: (context, box) => PlayScene(
        // Taller than wide places, to use the screen.
        aspect:
            tier.columns /
            (tier.rows *
                (box.maxHeight / tier.rows / (box.maxWidth / tier.columns))
                    .clamp(1.0, 1.5)),
        most: 560,
        painter: (size, tone) => _GroundPainter(
          puzzle: _puzzle,
          tone: tone,
          style: playText(context, 15),
          named: named,
        ),
        layers: (size) => [
          if (!settled)
            Positioned.fill(
              child: ExcludeSemantics(
                child: RepaintBoundary(
                  child: CustomPaint(
                    painter: _DiscPainter(
                      puzzle: _puzzle,
                      motion: _motion,
                      segment: _moves ? null : run.segment,
                      marked: run.phase == MovingTargetPhase.mark
                          ? _puzzle.marked
                          : const {},
                      swapped: widget.swapped,
                      outline: PlayTheme.of(context).outline,
                    ),
                  ),
                ),
              ),
            ),
        ],
        spots: (size) => [
          if (settled)
            for (var slot = 0; slot < _puzzle.slots; slot++)
              SceneSpot(
                at: Rect.fromLTWH(
                  slot % tier.columns * size.width / tier.columns,
                  slot ~/ tier.columns * size.height / tier.rows,
                  size.width / tier.columns,
                  size.height / tier.rows,
                ).deflate(1),
                tapKey: actionKey(MovingTargetRun.pick(slot)),
                label: open
                    ? copy.movingTargetSlot(_slot(_puzzle, slot))
                    : copy.movingTargetReviewedSlot(
                        _slot(_puzzle, slot),
                        _status(copy, slot),
                      ),
                selected: open ? run.picked.contains(slot) : null,
                onTap: open && run.canApply(MovingTargetRun.pick(slot))
                    ? () => widget.send(MovingTargetRun.pick(slot))
                    : null,
                child: _Disc(
                  size: _disc(size, _puzzle),
                  picked: run.picked.contains(slot),
                  target: run.reviewing
                      ? _puzzle.targetSlots.contains(slot)
                      : null,
                ),
              ),
        ],
      ),
    );
  }

  String _status(AppLocalizations copy, int slot) {
    final picked = widget.run.picked.contains(slot);
    return _puzzle.targetSlots.contains(slot)
        ? picked
              ? copy.movingTargetMatched
              : copy.movingTargetMissed
        : picked
        ? copy.movingTargetExtra
        : copy.movingTargetIgnored;
  }
}

/// Width of a disc.
double _disc(Size size, MovingTargetPuzzle puzzle) =>
    size.width / puzzle.tier.columns * .58;

/// A disc that has stopped, to choose or judged ([target] is then set).
class _Disc extends StatelessWidget {
  const _Disc({required this.size, required this.picked, required this.target});

  final double size;
  final bool picked;
  final bool? target;

  @override
  Widget build(BuildContext context) {
    final target = this.target;
    final missed = target == true && !picked;
    final face = target == null
        ? (picked ? PlayTone.lit : PlayTone.plain)
        : picked
        ? (target ? PlayTone.right : PlayTone.wrong)
        : PlayTone.plain;
    return Center(
      child: Opacity(
        opacity: target == false && !picked ? .5 : 1,
        child: Stack(
          alignment: Alignment.center,
          children: [
            SizedBox.square(
              dimension: size,
              child: CustomPaint(
                painter: _OneDisc(face, PlayTheme.of(context).outline),
                child: Center(
                  child: target == null && !picked
                      ? null
                      : target == false && !picked
                      ? null
                      : VerdictMark(
                          target ?? true,
                          1,
                          missed
                              ? PlayTone.right
                              : target == null
                              ? PlayTone.onFace
                              : PlayTone.onVerdict,
                          size * .42,
                        ),
                ),
              ),
            ),
            if (missed)
              IgnorePointer(
                child: SizedBox.square(
                  dimension: size + 8,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: PlayTone.right, width: 5),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// The same disc whether it moves or not.
void _paintDisc(Canvas canvas, Offset c, double r, Color face, Color? outline) {
  canvas
    ..drawCircle(
      c + const Offset(0, 3),
      r,
      Paint()..color = PlayTone.edge(face),
    )
    ..drawCircle(c - const Offset(0, 2), r, Paint()..color = face);
  if (outline != null) {
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..color = outline
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }
}

class _OneDisc extends CustomPainter {
  const _OneDisc(this.face, this.outline);

  final Color face;
  final Color? outline;

  @override
  void paint(Canvas canvas, Size size) => _paintDisc(
    canvas,
    size.center(Offset.zero),
    size.width / 2,
    face,
    outline,
  );

  @override
  bool shouldRepaint(_OneDisc old) =>
      old.face != face || old.outline != outline;
}

class _GroundPainter extends CustomPainter {
  const _GroundPainter({
    required this.puzzle,
    required this.tone,
    required this.style,
    required this.named,
  });

  final MovingTargetPuzzle puzzle;
  final PlayTone tone;
  final TextStyle style;

  /// Writes the name of each place into its corner.
  final bool named;

  @override
  void paint(Canvas canvas, Size size) {
    final tier = puzzle.tier;
    final w = size.width / tier.columns, h = size.height / tier.rows;
    for (var slot = 0; slot < puzzle.slots; slot++) {
      final at = Rect.fromLTWH(
        slot % tier.columns * w,
        slot ~/ tier.columns * h,
        w,
        h,
      );
      canvas.drawCircle(at.center, w * .33, Paint()..color = tone.ground);
      if (named) {
        paintLabel(
          canvas,
          at.topLeft + const Offset(14, 11),
          _slot(puzzle, slot),
          style,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_GroundPainter old) =>
      old.puzzle != puzzle || old.tone != tone || old.named != named;
}

class _DiscPainter extends CustomPainter {
  _DiscPainter({
    required this.puzzle,
    required this.motion,
    required this.segment,
    required this.marked,
    required this.swapped,
    required this.outline,
  }) : super(repaint: segment == null ? motion : null);

  final MovingTargetPuzzle puzzle;
  final Animation<double> motion;

  /// Null while [motion] says where everything is.
  final int? segment;
  final Set<int> marked;
  final List<MovingSwap> swapped;
  final Color? outline;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width / puzzle.tier.columns;
    final h = size.height / puzzle.tier.rows;
    Offset at(MovingPoint p) => Offset(p.x * w, p.y * h);
    final r = _disc(size, puzzle) / 2;
    final progress = segment?.toDouble() ?? motion.value * puzzle.swaps.length;
    for (var piece = 0; piece < puzzle.slots; piece++) {
      final c = at(puzzle.position(piece, progress));
      final lit = marked.contains(piece);
      _paintDisc(canvas, c, r, lit ? PlayTone.lit : PlayTone.plain, outline);
      if (lit) {
        // A diamond, as in the memory games.
        final d = r * .5, o = c - const Offset(0, 2);
        canvas.drawPath(
          Path()..addPolygon([
            o - Offset(0, d),
            o + Offset(d, 0),
            o + Offset(0, d),
            o - Offset(d, 0),
          ], true),
          Paint()..color = PlayTone.onFace,
        );
      }
    }
    // Step by step: which two have just changed places.
    for (final swap in swapped) {
      final a = at(puzzle.center(swap.first));
      final b = at(puzzle.center(swap.second));
      final along = (b - a) / (b - a).distance;
      final side = Offset(-along.dy, along.dx);
      final from = a + along * (r * .55), to = b - along * (r * .55);
      final pen = Paint()
        ..color = PlayTone.onFace
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(
        from,
        to,
        Paint()
          ..color = PlayTone.lit
          ..strokeWidth = 12
          ..strokeCap = StrokeCap.round,
      );
      canvas.drawLine(from, to, pen);
      for (final (tip, way) in [(from, along), (to, -along)]) {
        canvas
          ..drawLine(tip, tip + (way + side) * 9, pen)
          ..drawLine(tip, tip + (way - side) * 9, pen);
      }
    }
  }

  @override
  bool shouldRepaint(_DiscPainter old) => true;
}

String _slot(MovingTargetPuzzle puzzle, int slot) =>
    '${String.fromCharCode(65 + slot % puzzle.tier.columns)}${slot ~/ puzzle.tier.columns + 1}';

String _locations(MovingTargetPuzzle puzzle, Iterable<int> cells) =>
    cells.map((cell) => _slot(puzzle, cell)).join(', ');
