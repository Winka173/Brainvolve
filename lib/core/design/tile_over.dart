import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderRepaintBoundary;

import '../audio/haptics.dart';
import 'candy_pieces.dart';
import 'motion.dart';

/// The whole app turned over tile by tile when [look] changes (light to dark,
/// more contrast): the old screen leaves in a wave of blocks that starts under
/// the finger, and a few blocks of the app icon jump at its edge. Wraps the
/// app's navigator. The new look is under it at once and can be used; with
/// reduced motion or lighter effects it is simply there.
class TileOver extends StatefulWidget {
  const TileOver({super.key, required this.look, required this.child});

  final Object look;
  final Widget child;

  static const length = Duration(milliseconds: 780);

  @override
  State<TileOver> createState() => TileOverState();
}

@visibleForTesting
class TileOverState extends State<TileOver>
    with SingleTickerProviderStateMixin {
  final _whole = GlobalKey();
  late final _play = AnimationController(vsync: this, duration: TileOver.length)
    ..addStatusListener((s) {
      if (s.isCompleted) _clear();
    });
  ui.Image? _old;
  Offset? _touch;
  DateTime? _touchedAt;
  Offset _from = Offset.zero;

  bool get turning => _old != null;

  @override
  void initState() {
    super.initState();
    _play;
    CandyPieces.warm();
    GestureBinding.instance.pointerRouter.addGlobalRoute(_watch);
  }

  void _watch(PointerEvent event) {
    if (event is! PointerUpEvent) return;
    _touch = event.position;
    _touchedAt = DateTime.now();
  }

  @override
  void didUpdateWidget(TileOver oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.look == widget.look || !Motion.celebrate(context)) return;
    final box = _whole.currentContext?.findRenderObject();
    if (box is! RenderRepaintBoundary || !box.hasSize) return;
    try {
      final shot = box.toImageSync(
        pixelRatio: math.min(2, MediaQuery.devicePixelRatioOf(context)),
      );
      _old?.dispose();
      _old = shot;
      // From the finger; a change made elsewhere (the system) starts on top.
      final at = _touchedAt;
      final fresh =
          at != null &&
          DateTime.now().difference(at) < const Duration(seconds: 2);
      _from = fresh && _touch != null
          ? box.globalToLocal(_touch!)
          : Offset(box.size.width / 2, 0);
      if (fresh) Haptics.selection();
      _play.forward(from: 0);
    } on Object {
      // Not drawn yet: the new look simply shows.
    }
  }

  void _clear() {
    _old?.dispose();
    _old = null;
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    GestureBinding.instance.pointerRouter.removeGlobalRoute(_watch);
    _play.dispose();
    _old?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.passthrough,
    children: [
      RepaintBoundary(key: _whole, child: widget.child),
      if (_old case final old?)
        Positioned.fill(
          child: IgnorePointer(
            child: CustomPaint(painter: _TilePainter(_play, old, _from)),
          ),
        ),
    ],
  );
}

class _TilePainter extends CustomPainter {
  _TilePainter(this.play, this.old, this.from) : super(repaint: play);

  final Animation<double> play;
  final ui.Image old;
  final Offset from;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final side = math.max(size.shortestSide / 6, 64.0);
    final columns = (size.width / side).ceil(),
        rows = (size.height / side).ceil();
    final scale = old.width / size.width;
    double far(Offset p) => (p - from).distance;
    final most = [
      Offset.zero,
      Offset(size.width, 0),
      Offset(0, size.height),
      size.bottomRight(Offset.zero),
    ].map(far).reduce(math.max);
    final paint = Paint()..filterQuality = FilterQuality.low;
    final jumps = <(Offset, int, double)>[];
    for (var row = 0; row < rows; row++) {
      for (var column = 0; column < columns; column++) {
        final rect = Rect.fromLTWH(
          column * side,
          row * side,
          math.min(side, size.width - column * side),
          math.min(side, size.height - row * side),
        );
        final n = row * columns + column;
        // The wave reaches the farthest tile at 62% of the time; each takes
        // the rest to go, never quite in step with its neighbours.
        final start =
            far(rect.center) / most * .58 + ((n * 37) % 11) / 11 * .05;
        final t = ((play.value - start) / .34).clamp(0.0, 1.0);
        if (t >= 1) continue;
        final source = Rect.fromLTWH(
          rect.left * scale,
          rect.top * scale,
          rect.width * scale,
          rect.height * scale,
        );
        if (t == 0) {
          canvas.drawImageRect(old, source, rect, paint);
          continue;
        }
        // Lifts a touch, then drops away, turning as it goes.
        final lift = math.sin(math.min(t * 2.4, 1) * math.pi) * .07;
        final gone = Curves.easeInCubic.transform(t);
        final k = (1 + lift) * (1 - gone);
        canvas
          ..save()
          ..translate(rect.center.dx, rect.center.dy + 26 * gone)
          ..rotate((n.isEven ? 1 : -1) * gone * .7)
          ..scale(k);
        final own = Rect.fromCenter(
          center: Offset.zero,
          width: rect.width,
          height: rect.height,
        );
        canvas
          ..clipRRect(
            RRect.fromRectAndRadius(
              own,
              Radius.circular(side * .24 * math.min(t * 4, 1)),
            ),
          )
          ..drawImageRect(old, source, own, paint)
          ..restore();
        if ((n * 7) % 9 == 0) jumps.add((rect.center, n ~/ 9, t));
      }
    }
    // A few of the icon's blocks jump out at the edge of the wave.
    for (final (at, n, t) in jumps) {
      final up = math.sin(t * math.pi);
      CandyPieces.draw(
        canvas,
        n,
        at + Offset(0, -side * .7 * up),
        side * .46 * math.min(1, up * 1.6),
        angle: (n.isEven ? 1 : -1) * (t - .5) * 1.6,
      );
    }
  }

  @override
  bool shouldRepaint(_TilePainter old) =>
      old.play != play || old.old != this.old || old.from != from;
}
