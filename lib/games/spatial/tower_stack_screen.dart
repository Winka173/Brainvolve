import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/design/motion.dart';
import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import '../framework/play/play.dart';
import '../problem_solving/machine_round.dart';
import 'tower_stack_rules.dart';
import 'tower_stack_session.dart';

class TowerStackScreen extends StatelessWidget {
  const TowerStackScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final TowerStackStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      TowerStackRun,
      TowerStackSession,
      TowerStackConflict
    >(
      initialSeed: initialSeed,
      title: copy.towerStackTitle,
      introduction: copy.towerStackIntro,
      resultTitle: copy.towerStackResult,
      resultSummary: (copy, run) =>
          copy.towerStackSummary(run.height, run.perfectDrops),
      tierDescription: (index) =>
          copy.towerStackScope(TowerStackTier.values[index].target),
      practice: () => TowerStackRun(TowerStackDeck.practice()),
      playRound: _play,
      actions: (
        active: store.activeTowerStack,
        latest: store.latestTowerStack,
        start: (seed, tier) => store.startTowerStack(
          seed: seed,
          tier: TowerStackTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveTowerStack(session, action, activeMs: elapsed),
        saveTime: store.saveTowerStackTime,
        discard: store.discardTowerStack,
      ),
    );
  }
}

final _tower = GlobalKey<_TowerState>();

PlayRound _play(
  BuildContext context,
  TowerStackRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final target = run.deck.tier.target;
  final asks = [
    PlayAsk(copy.towerStackStatus(run.height, target)),
    PlayAsk(copy.towerStackDone(run.height)),
    PlayAsk(copy.towerStackMissed(run.height)),
  ];
  final ask =
      asks[!run.reviewing
          ? 0
          : run.correct
          ? 1
          : 2];
  return PlayRound(
    ask: ask,
    asks: asks,
    said: run.reviewing ? saidVerdict(context, run.correct, ask.title) : null,
    figure: '${run.height}/$target',
    figureLabel: copy.towerStackStatus(run.height, target),
    progress: run.height / target,
    minBoard: 260,
    hold: 1500,
    action: FilledButton(
      key: actionKey('drop'),
      onPressed: act == null || run.reviewing
          ? null
          : () => _tower.currentState?._drop(),
      child: Text(copy.towerStackDrop),
    ),
    board: _Tower(key: _tower, run: run, act: act),
  );
}

/// The tower and the block that slides above it. Every frame only paints the
/// block again; a drop reads the slide at the moment of the touch.
class _Tower extends StatefulWidget {
  const _Tower({super.key, required this.run, required this.act});

  final TowerStackRun run;
  final ValueChanged<String>? act;

  @override
  State<_Tower> createState() => _TowerState();
}

class _TowerState extends State<_Tower> with TickerProviderStateMixin {
  late final _slide = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: widget.run.deck.tier.sweepMs),
    // The slide is the game, not decoration.
    animationBehavior: AnimationBehavior.preserve,
  );

  /// What was cut off falls out of sight.
  late final _fall = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
    value: 1,
  );
  StackBlock? _cut;
  var _cutHeight = 0;

  int get _range => TowerStackDeck.width - widget.run.nextWidth;

  /// The sliding block's left edge now.
  int get left {
    final t = widget.run.nextFromLeft ? _slide.value : 1 - _slide.value;
    return (t * _range).round();
  }

  @override
  void initState() {
    super.initState();
    _start();
  }

  void _start() {
    if (!widget.run.reviewing && widget.act != null && !_slide.isAnimating) {
      _slide.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(_Tower old) {
    super.didUpdateWidget(old);
    if (widget.run.height != _height) {
      _height = widget.run.height;
      _slide.value = 0;
    }
    _start();
  }

  late int _height = widget.run.height;

  @override
  void dispose() {
    _slide.dispose();
    _fall.dispose();
    super.dispose();
  }

  void _drop() {
    final act = widget.act, run = widget.run;
    final left = this.left;
    final action = TowerStackRun.dropAction(left);
    if (act == null || !run.canApply(action) || !_slide.isAnimating) return;
    _slide.stop();
    HapticFeedback.lightImpact();
    if (!Motion.still(context)) {
      final off = left - run.top.left, width = run.nextWidth;
      _cut = off.abs() <= 1
          ? null
          : off.abs() >= width
          ? (left: left, width: width)
          : off > 0
          ? (left: run.top.left + width, width: off)
          : (left: left, width: -off);
      _cutHeight = run.height + 1;
      if (_cut != null) _fall.forward(from: 0);
    }
    act(action);
  }

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final run = widget.run;
    return Semantics(
      button: !run.reviewing,
      label: copy.towerStackBoard(run.height, run.nextWidth),
      onTap: run.reviewing ? null : _drop,
      excludeSemantics: true,
      // The touch itself drops the block: a tap gesture would wait to see
      // whether the page is being scrolled.
      child: Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: (_) => _drop(),
        child: LayoutBuilder(
          builder: (context, box) => PlayScene(
            most: 560,
            pad: 8,
            aspect: math.min(box.maxWidth, 560) / box.maxHeight,
            painter: (size, tone) => _TowerPainter(run, tone),
            layers: (size) => [
              Positioned.fill(
                child: RepaintBoundary(
                  child: CustomPaint(
                    painter: _MovingPainter(
                      this,
                      PlayTheme.of(context).outline,
                    ),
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

/// Height of a block, so that the whole tower fits with the block above it.
double _storey(Size size, TowerStackRun run) =>
    math.min(size.height / (run.deck.tier.target + 3.4), 44);

Rect _block(Size size, TowerStackRun run, double left, int width, double at) {
  final unit = size.width / TowerStackDeck.width;
  final high = _storey(size, run);
  return Rect.fromLTWH(
    left * unit,
    size.height - (at + 1) * high,
    width * unit,
    high - 1,
  );
}

void _paintBlock(Canvas canvas, Rect rect, Color face, Color? outline) {
  canvas
    ..save()
    ..translate(rect.left, rect.top);
  SlabPainter(
    face: face,
    depth: math.min(6, rect.height * .22),
    radius: math.min(6, rect.width / 2),
    outline: outline,
  ).paint(canvas, rect.size);
  canvas.restore();
}

class _TowerPainter extends CustomPainter {
  const _TowerPainter(this.run, this.tone);

  final TowerStackRun run;
  final PlayTone tone;

  @override
  void paint(Canvas canvas, Size size) {
    // The height to reach.
    final goal = _block(
      size,
      run,
      0,
      TowerStackDeck.width,
      run.deck.tier.target.toDouble(),
    ).top;
    final pen = Paint()
      ..color = tone.ink.withValues(alpha: .55)
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;
    for (var x = 4.0; x < size.width; x += 14) {
      canvas.drawLine(Offset(x, goal), Offset(x + 6, goal), pen);
    }
    for (final (i, block) in run.blocks.indexed) {
      final last = i == run.blocks.length - 1;
      _paintBlock(
        canvas,
        _block(size, run, block.left.toDouble(), block.width, i.toDouble()),
        run.reviewing && last
            ? run.correct
                  ? PlayTone.right
                  : PlayTone.wrong
            : i == 0
            ? PlayCell.fixed
            : PlayTone.letter(i - 1),
        tone.outline,
      );
    }
    if (!run.reviewing) return;
    // A tick or a cross over the top, so that colour is not the only sign.
    final top = _block(
      size,
      run,
      run.top.left.toDouble(),
      run.top.width,
      run.height.toDouble(),
    );
    final c = Offset(top.center.dx, math.max(16, top.top - 20));
    canvas.drawCircle(
      c,
      14,
      Paint()..color = run.correct ? PlayTone.right : PlayTone.wrong,
    );
    final mark = Paint()
      ..color = PlayTone.onVerdict
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 3.5;
    canvas.drawPath(
      run.correct
          ? (Path()..addPolygon([
              c + const Offset(-6, 0),
              c + const Offset(-1.5, 5),
              c + const Offset(6.5, -4.5),
            ], false))
          : (Path()
              ..moveTo(c.dx - 5, c.dy - 5)
              ..lineTo(c.dx + 5, c.dy + 5)
              ..moveTo(c.dx - 5, c.dy + 5)
              ..lineTo(c.dx + 5, c.dy - 5)),
      mark,
    );
  }

  @override
  bool shouldRepaint(_TowerPainter old) => true;
}

class _MovingPainter extends CustomPainter {
  _MovingPainter(this.tower, this.outline)
    : super(repaint: Listenable.merge([tower._slide, tower._fall]));

  final _TowerState tower;
  final Color? outline;

  @override
  void paint(Canvas canvas, Size size) {
    final run = tower.widget.run;
    if (!run.reviewing) {
      final t = run.nextFromLeft ? tower._slide.value : 1 - tower._slide.value;
      _paintBlock(
        canvas,
        _block(
          size,
          run,
          t * (TowerStackDeck.width - run.nextWidth),
          run.nextWidth,
          run.height + 2,
        ),
        PlayTone.lit,
        outline,
      );
    }
    if (tower._cut case final cut? when tower._fall.value < 1) {
      final t = tower._fall.value;
      final rect = _block(
        size,
        run,
        cut.left.toDouble(),
        cut.width,
        tower._cutHeight.toDouble(),
      ).shift(Offset(0, t * t * size.height));
      canvas
        ..save()
        ..clipRect(Offset.zero & size);
      _paintBlock(canvas, rect, PlayCell.fixed, outline);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_MovingPainter old) => true;
}
