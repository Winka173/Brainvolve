import 'dart:math' as math;

import 'package:flutter/material.dart';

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
    if (!MediaQuery.disableAnimationsOf(context) && !_controller.isAnimating) {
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
class CelebrationBurst extends StatelessWidget {
  const CelebrationBurst({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 1300),
      builder: (context, t, child) => CustomPaint(
        foregroundPainter: t < 1 ? _Confetti(t) : null,
        child: child,
      ),
      child: child,
    );
  }
}

class _Confetti extends CustomPainter {
  _Confetti(this.t);

  final double t;
  static const _colors = [
    Color(0xffffc800),
    Color(0xffff4b4b),
    Color(0xff1cb0f6),
    Color(0xff58cc02),
    Color(0xffce82ff),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final random = math.Random(11);
    final eased = Curves.easeOutCubic.transform(t);
    final paint = Paint();
    for (var i = 0; i < 28; i++) {
      final x = size.width * random.nextDouble();
      final drift = (random.nextDouble() - .5) * 60 * eased;
      final y = -10 + (size.height * .9) * eased * (.5 + random.nextDouble());
      paint.color = _colors[i % _colors.length].withValues(alpha: 1 - t);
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
