import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'motion.dart';

/// A gentle float of a few pixels that plays three times and stops, so
/// screens settle; nothing moves with reduced motion.
class Breathe extends StatefulWidget {
  const Breathe({super.key, required this.child, this.delay = Duration.zero});

  final Widget child;
  final Duration delay;

  @override
  State<Breathe> createState() => _BreatheState();
}

class _BreatheState extends State<Breathe> with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (Motion.celebrate(context) && !_controller.isAnimating) {
      Future<void>.delayed(widget.delay, () {
        if (mounted && _controller.value == 0) {
          _controller.repeat(reverse: true, count: 6);
        }
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _controller,
    builder: (context, child) => Transform.translate(
      offset: Offset(0, -4 * Curves.easeInOut.transform(_controller.value)),
      child: child,
    ),
    child: widget.child,
  );
}

/// One burst of confetti that plays once when it first appears.
class CelebrationBurst extends StatefulWidget {
  const CelebrationBurst({super.key, required this.child});

  final Widget child;

  @override
  State<CelebrationBurst> createState() => _CelebrationBurstState();
}

class _CelebrationBurstState extends State<CelebrationBurst> {
  // Each burst picks its own pattern, so celebrations do not repeat exactly.
  static var _bursts = 0;
  late final _seed = 11 + 7 * _bursts++;

  @override
  Widget build(BuildContext context) {
    final child = widget.child;
    if (!Motion.celebrate(context)) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 1300),
      builder: (context, t, child) => CustomPaint(
        foregroundPainter: t < 1 ? _Confetti(t, _seed) : null,
        child: child,
      ),
      child: child,
    );
  }
}

class _Confetti extends CustomPainter {
  _Confetti(this.t, this.seed);

  final double t;
  final int seed;
  static const _colors = [
    Color(0xffffc800),
    Color(0xffff4b4b),
    Color(0xff1cb0f6),
    Color(0xff58cc02),
    Color(0xffce82ff),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final random = math.Random(seed);
    final eased = Curves.easeOutCubic.transform(t);
    final paint = Paint();
    for (var i = 0; i < 28; i++) {
      final x = size.width * random.nextDouble();
      final drift = (random.nextDouble() - .5) * 60 * eased;
      final y = -10 + (size.height * .9) * eased * (.5 + random.nextDouble());
      paint.color = _colors[(i + seed) % _colors.length].withValues(
        alpha: 1 - t,
      );
      canvas.save();
      canvas.translate(x + drift, y);
      canvas.rotate(t * 6 + i);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(-4, -2, 8, 4),
          const Radius.circular(1),
        ),
        paint,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_Confetti old) => old.t != t;
}

/// Scales a tappable card down slightly while it is pressed, and back with
/// a small overshoot on release (no motion when reduced).
class PressScale extends StatefulWidget {
  const PressScale({super.key, required this.child});

  final Widget child;

  @override
  State<PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<PressScale> {
  var _down = false;

  @override
  Widget build(BuildContext context) => Listener(
    onPointerDown: (_) => setState(() => _down = true),
    onPointerUp: (_) => setState(() => _down = false),
    onPointerCancel: (_) => setState(() => _down = false),
    child: AnimatedScale(
      scale: _down && !Motion.still(context) ? .97 : 1,
      duration: Motion.of(context, MotionToken.fastSpatial),
      curve: Motion.curve(context, MotionToken.fastSpatial),
      child: widget.child,
    ),
  );
}

/// What a dragged piece looks like under the finger: lifted, slightly
/// larger and tilted, so the drag reads as picking something up.
class LiftedDrag extends StatelessWidget {
  const LiftedDrag({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Transform.rotate(
    angle: Motion.still(context) ? 0 : -.035,
    child: Transform.scale(
      scale: Motion.still(context) ? 1 : 1.06,
      child: Material(
        type: MaterialType.transparency,
        elevation: 8,
        shadowColor: const Color(0x55000000),
        child: child,
      ),
    ),
  );
}

/// A small label showing where to tap first; it fades in once and leaves
/// with the first action. It never loops, so game timers are unaffected.
class FirstTapHint extends StatelessWidget {
  const FirstTapHint({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Semantics(
      liveRegion: true,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: Motion.of(context, MotionToken.effects),
        builder: (context, t, child) => Opacity(opacity: t, child: child),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: colors.secondaryContainer,
            borderRadius: BorderRadius.circular(99),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.touch_app_rounded,
                size: 18,
                color: colors.onSecondaryContainer,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  style: TextStyle(color: colors.onSecondaryContainer),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
