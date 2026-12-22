import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/design/motion.dart';
import 'play_tone.dart';

/// Splits [count] pieces into [rows] rows that differ by at most one, with
/// the longer rows first.
List<int> packRows(int count, int rows) {
  final base = count ~/ rows, extra = count % rows;
  return [for (var r = 0; r < rows; r++) base + (r < extra ? 1 : 0)];
}

/// Places pieces so they are as large as the space allows, centred, all the
/// same size. Without [columns] it picks the number of rows that gives the
/// largest pieces.
List<Rect> packPieces(
  int count,
  Size space, {
  int? columns,
  double gap = 12,
  double minAspect = .78,
  double maxAspect = 1.55,
  double maxWidth = 230,
  bool rtl = false,
}) {
  (double, double, int)? best;
  final options = columns == null
      ? [for (var r = 1; r <= count; r++) r]
      : [(count / columns).ceil()];
  for (final rows in options) {
    final across = columns ?? (count / rows).ceil();
    var w = math.min(maxWidth, (space.width - gap * (across - 1)) / across);
    final room = (space.height - gap * (rows - 1)) / rows;
    if (w <= 0 || room <= 0) continue;
    final h = math.min(room, w * maxAspect);
    if (h < w * minAspect) w = h / minAspect;
    // The picture on a piece is limited by its short side first.
    final score = math.min(w, h) + .15 * math.max(w, h);
    if (best == null ||
        score > math.min(best.$1, best.$2) + .15 * math.max(best.$1, best.$2)) {
      best = (w, h, rows);
    }
  }
  final (w, h, rows) = best ?? (0.0, 0.0, 1);
  final top = (space.height - h * rows - gap * (rows - 1)) / 2;
  final out = <Rect>[];
  for (final (row, n)
      in (columns == null
              ? packRows(count, rows)
              : [
                  for (var r = 0; r < rows; r++)
                    math.min(columns, count - r * columns),
                ])
          .indexed) {
    final left = (space.width - w * n - gap * (n - 1)) / 2;
    for (var i = 0; i < n; i++) {
      final at = rtl ? n - 1 - i : i;
      out.add(
        Rect.fromLTWH(left + at * (w + gap), top + row * (h + gap), w, h),
      );
    }
  }
  return out;
}

/// A board of equal pieces that fills its space. With [columns] it is a grid
/// on a tray; without, a free arrangement with a well under each piece.
class PlayGrid extends StatelessWidget {
  const PlayGrid({
    super.key,
    required this.count,
    required this.builder,
    this.columns,
    this.maxWidth = 230,
    this.minAspect = .78,
    this.maxAspect = 1.55,
  });

  final int count;
  final int? columns;
  final double maxWidth;

  /// Height against width.
  final double minAspect, maxAspect;
  final Widget Function(BuildContext context, int index) builder;

  /// The least height a board of [count] pieces is usable at.
  static double least(int count, {int? columns}) {
    final across = columns ?? (count <= 4 ? 2 : 3);
    return (count / across).ceil() * 66.0 + 12;
  }

  @override
  Widget build(BuildContext context) {
    final tray = columns != null;
    return LayoutBuilder(
      builder: (context, box) {
        final pad = tray ? 12.0 : 0.0;
        // The tray and the entrance need a little air.
        final inner = Size(
          math.max(0, box.maxWidth - pad * 2),
          math.max(0, box.maxHeight - pad * 2 - 4),
        );
        final rects = [
          for (final r in packPieces(
            count,
            inner,
            columns: columns,
            gap: tray ? math.min(9, inner.width * .03) : 12,
            maxWidth: maxWidth,
            minAspect: minAspect,
            maxAspect: maxAspect,
            rtl: Directionality.of(context) == TextDirection.rtl,
          ))
            r.shift(Offset(pad, pad)),
        ];
        final radius = (rects.first.shortestSide * .19).clamp(10.0, 30.0);
        return Stack(
          clipBehavior: Clip.none,
          children: [
            if (tray)
              Positioned.fromRect(
                rect: rects.reduce((a, b) => a.expandToInclude(b)).inflate(pad),
                child: PlayWell(radius: radius + pad),
              ),
            for (final (i, rect) in rects.indexed)
              Positioned.fromRect(
                key: ValueKey(i),
                rect: rect,
                child: FocusTraversalOrder(
                  order: NumericFocusOrder(i.toDouble()),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (!tray)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: PlayWell(radius: radius),
                        ),
                      builder(context, i),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

/// An empty place in the ground.
class PlayWell extends StatelessWidget {
  const PlayWell({super.key, this.radius = 20, this.child});

  final double radius;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final tone = PlayTheme.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: tone.well,
        borderRadius: BorderRadius.circular(radius),
        border: tone.outline == null
            ? null
            : Border.all(color: tone.outline!, width: 2),
      ),
      child: child,
    );
  }
}

/// Carries a piece between places in a [Stack]: when [place] changes it flies
/// there in an arc and changes size on the way. Resizing the window only
/// moves it.
class PlayMover extends StatefulWidget {
  const PlayMover({
    super.key,
    required this.place,
    required this.rect,
    required this.child,
  });

  final Object place;
  final Rect rect;
  final Widget child;

  @override
  State<PlayMover> createState() => _PlayMoverState();
}

class _PlayMoverState extends State<PlayMover>
    with SingleTickerProviderStateMixin {
  late final _fly = AnimationController(
    vsync: this,
    value: 1,
    duration: const Duration(milliseconds: 250),
  );
  late Rect _start = widget.rect;

  Rect _at(Rect to) {
    final p = Curves.easeInOut.transform(_fly.value);
    return Rect.lerp(
      _start,
      to,
      p,
    )!.translate(0, -math.min(44, to.height * .6) * math.sin(p * math.pi));
  }

  @override
  void didUpdateWidget(PlayMover old) {
    super.didUpdateWidget(old);
    if (old.place == widget.place) return;
    _start = _at(old.rect);
    Motion.still(context) ? _fly.value = 1 : _fly.forward(from: 0);
  }

  @override
  void dispose() {
    _fly.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _fly,
    child: widget.child,
    builder: (context, child) => Positioned.fromRect(
      rect: _fly.value >= 1 ? widget.rect : _at(widget.rect),
      child: child!,
    ),
  );
}
