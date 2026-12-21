import 'package:flutter/material.dart';

import '../framework/candy_mark.dart';
import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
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
      buildBoard: _board,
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

List<Widget> _board(
  BuildContext context,
  MovingTargetRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final puzzle = run.puzzle;
  final marked = puzzle.marked.toList()..sort();
  return switch (run.phase) {
    MovingTargetPhase.mark => [
      ChoiceHeading(copy.movingTargetStudy),
      const SizedBox(height: 6),
      Text(copy.movingTargetMarked(_locations(puzzle, marked))),
      const SizedBox(height: 9),
      _Field(puzzle: puzzle, progress: 0, marked: puzzle.marked),
      const SizedBox(height: 13),
      FilledButton(
        onPressed: act == null ? null : () => act(MovingTargetRun.startAction),
        child: Text(copy.movingTargetStart),
      ),
    ],
    MovingTargetPhase.track when run.mode == MovingTargetMode.motion => [
      _MotionStage(
        key: ValueKey(run.round),
        puzzle: puzzle,
        continueToSelection: act == null
            ? null
            : () => act(MovingTargetRun.selectAction),
      ),
    ],
    MovingTargetPhase.track => [
      ChoiceHeading(
        copy.movingTargetSwapHeading(run.segment, puzzle.swaps.length),
      ),
      const SizedBox(height: 7),
      if (run.segment > 0)
        for (final swap in puzzle.swaps[run.segment - 1])
          Text(
            copy.movingTargetSwapped(
              _slot(puzzle, swap.first),
              _slot(puzzle, swap.second),
            ),
          ),
      if (run.segment == 0) Text(copy.movingTargetStepHelp),
      const SizedBox(height: 9),
      _Field(puzzle: puzzle, progress: run.segment.toDouble()),
      const SizedBox(height: 13),
      FilledButton(
        onPressed: act == null
            ? null
            : () => act(
                run.segment < puzzle.swaps.length
                    ? MovingTargetRun.nextSwapAction
                    : MovingTargetRun.selectAction,
              ),
        child: Text(
          run.segment < puzzle.swaps.length
              ? copy.movingTargetNextSwap
              : copy.movingTargetChoose,
        ),
      ),
    ],
    MovingTargetPhase.select || MovingTargetPhase.review => [
      ChoiceHeading(
        run.reviewing
            ? copy.movingTargetGrade(run.matches, puzzle.marked.length)
            : copy.movingTargetChoose,
      ),
      const SizedBox(height: 7),
      Text(
        run.reviewing
            ? copy.movingTargetAnswer(
                _locations(puzzle, puzzle.targetSlots.toList()..sort()),
              )
            : copy.movingTargetSelected(
                run.picked.length,
                puzzle.marked.length,
              ),
      ),
      const SizedBox(height: 9),
      _SelectionBoard(run: run, act: act),
      if (!run.reviewing) ...[
        const SizedBox(height: 13),
        FilledButton(
          onPressed: act == null || !run.canApply(MovingTargetRun.gradeAction)
              ? null
              : () => act(MovingTargetRun.gradeAction),
          child: Text(copy.movingTargetCheck),
        ),
      ],
    ],
  };
}

class _MotionStage extends StatefulWidget {
  const _MotionStage({
    required super.key,
    required this.puzzle,
    required this.continueToSelection,
  });

  final MovingTargetPuzzle puzzle;
  final VoidCallback? continueToSelection;

  @override
  State<_MotionStage> createState() => _MotionStageState();
}

class _MotionStageState extends State<_MotionStage>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: Duration(
      milliseconds: widget.puzzle.swaps.length * widget.puzzle.tier.segmentMs,
    ),
    animationBehavior: AnimationBehavior.preserve,
  );
  var _settled = false;

  @override
  void initState() {
    super.initState();
    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) setState(() => _settled = true);
    });
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ChoiceHeading(
          _settled ? copy.movingTargetSettled : copy.movingTargetTrack,
        ),
        const SizedBox(height: 8),
        AnimatedBuilder(
          animation: _controller,
          builder: (context, _) => _Field(
            puzzle: widget.puzzle,
            progress: _controller.value * widget.puzzle.swaps.length,
          ),
        ),
        const SizedBox(height: 13),
        FilledButton(
          onPressed: _settled ? widget.continueToSelection : null,
          child: Text(copy.movingTargetChoose),
        ),
      ],
    );
  }
}

class _Field extends StatelessWidget {
  const _Field({
    required this.puzzle,
    required this.progress,
    this.marked = const {},
  });

  final MovingTargetPuzzle puzzle;
  final double progress;
  final Set<int> marked;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return _frame(
      puzzle,
      colors,
      ExcludeSemantics(
        child: RepaintBoundary(
          child: CustomPaint(
            painter: _TrailPainter(puzzle, progress, marked, colors),
          ),
        ),
      ),
    );
  }
}

Widget _frame(MovingTargetPuzzle puzzle, ColorScheme colors, Widget board) =>
    Align(
      alignment: AlignmentDirectional.centerStart,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: AspectRatio(
          aspectRatio: puzzle.tier.columns / puzzle.tier.rows,
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: colors.outlineVariant),
              color: colors.surfaceContainerLow,
            ),
            child: board,
          ),
        ),
      ),
    );

class _TrailPainter extends CustomPainter {
  const _TrailPainter(this.puzzle, this.progress, this.marked, this.colors);

  final MovingTargetPuzzle puzzle;
  final double progress;
  final Set<int> marked;
  final ColorScheme colors;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / puzzle.tier.columns;
    final origin = (size.height - puzzle.tier.rows * scale) / 2;
    final guide = Paint()..color = colors.outlineVariant;
    for (var slot = 0; slot < puzzle.slots; slot++) {
      final point = puzzle.center(slot);
      canvas.drawCircle(
        Offset(point.x * scale, origin + point.y * scale),
        2,
        guide,
      );
    }
    final dot = Paint()..color = colors.primary;
    final ring = Paint()
      ..color = colors.tertiary
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    for (var identity = 0; identity < puzzle.slots; identity++) {
      final point = puzzle.position(identity, progress);
      final center = Offset(point.x * scale, origin + point.y * scale);
      canvas.drawCircle(center, scale * .19, dot);
      if (marked.contains(identity)) {
        canvas.drawCircle(center, scale * .24, ring);
        canvas.drawCircle(
          center,
          scale * .06,
          Paint()..color = colors.onPrimary,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_TrailPainter old) =>
      old.progress != progress ||
      old.puzzle != puzzle ||
      old.marked != marked ||
      old.colors != colors;
}

class _SelectionBoard extends StatelessWidget {
  const _SelectionBoard({required this.run, required this.act});

  final MovingTargetRun run;
  final ValueChanged<String>? act;

  @override
  Widget build(BuildContext context) {
    final puzzle = run.puzzle;
    final tier = puzzle.tier;
    final colors = Theme.of(context).colorScheme;
    return _frame(
      puzzle,
      colors,
      Column(
        children: [
          for (var row = 0; row < tier.rows; row++)
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var column = 0; column < tier.columns; column++)
                    Expanded(
                      child: _slotCell(context, row * tier.columns + column),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _slotCell(BuildContext context, int slot) {
    final copy = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final selected = run.picked.contains(slot);
    final expected = run.puzzle.targetSlots.contains(slot);
    final location = _slot(run.puzzle, slot);
    final action = MovingTargetRun.pick(slot);
    final label = copy.movingTargetSlot(location);
    final onPressed = act != null && run.canApply(action)
        ? () => act!(action)
        : null;
    final icon = selected ? CandyIcons.check : Icons.circle_outlined;
    if (run.reviewing) {
      final status = expected
          ? selected
                ? copy.movingTargetMatched
                : copy.movingTargetMissed
          : selected
          ? copy.movingTargetExtra
          : copy.movingTargetIgnored;
      return Semantics(
        label: copy.movingTargetReviewedSlot(location, status),
        excludeSemantics: true,
        container: true,
        child: Center(
          child: Icon(
            expected
                ? selected
                      ? CandyIcons.check
                      : Icons.add_circle_outline
                : selected
                ? Icons.cancel_outlined
                : Icons.circle_outlined,
            color: expected && selected
                ? colors.primary
                : selected || expected
                ? colors.error
                : colors.outline,
          ),
        ),
      );
    }
    return MergeSemantics(
      child: Semantics(
        checked: selected,
        child: TextButton(
          onPressed: onPressed,
          style: TextButton.styleFrom(
            padding: EdgeInsets.zero,
            minimumSize: Size.zero,
          ),
          child: Semantics(
            excludeSemantics: true,
            label: label,
            child: Icon(icon, size: 30),
          ),
        ),
      ),
    );
  }
}

String _slot(MovingTargetPuzzle puzzle, int slot) =>
    '${String.fromCharCode(65 + slot % puzzle.tier.columns)}${slot ~/ puzzle.tier.columns + 1}';

String _locations(MovingTargetPuzzle puzzle, Iterable<int> cells) =>
    cells.map((cell) => _slot(puzzle, cell)).join(', ');
