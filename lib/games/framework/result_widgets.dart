import 'dart:async';
import 'package:flutter/material.dart';
import '../../core/audio/feedback_audio.dart';
import '../../core/design/motion.dart';

/// One to three stars for a result (40, 70 and 90 points), each popping in
/// after the last.
class ResultStars extends StatefulWidget {
  const ResultStars({required this.points, super.key});

  final int points;

  static int earned(int points) => points >= 90
      ? 3
      : points >= 70
      ? 2
      : points >= 40
      ? 1
      : 0;

  @override
  State<ResultStars> createState() => _ResultStarsState();
}

class _ResultStarsState extends State<ResultStars> {
  final _timers = <Timer>[];

  int get points => widget.points;

  @override
  void initState() {
    super.initState();
    // A drum hit as each earned star lands.
    for (var i = 0; i < ResultStars.earned(points); i++) {
      _timers.add(
        Timer(Duration(milliseconds: 260 + 180 * i), () {
          if (mounted) FeedbackAudio.drum(context, hit: true);
        }),
      );
    }
  }

  @override
  void dispose() {
    for (final timer in _timers) {
      timer.cancel();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final count = ResultStars.earned(points);
    final still = Motion.still(context);
    final empty = Theme.of(context).colorScheme.outlineVariant;
    return ExcludeSemantics(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < 3; i++)
            TweenAnimationBuilder<double>(
              tween: Tween(begin: still ? 1 : 0, end: 1),
              duration: still
                  ? Duration.zero
                  : Duration(milliseconds: 500 + 180 * i),
              builder: (context, t, child) {
                final local = ((t * (500 + 180 * i) - 180 * i) / 500).clamp(
                  0.0,
                  1.0,
                );
                final pop = i < count
                    ? Curves.elasticOut.transform(local)
                    : 1.0;
                return Transform.rotate(
                  angle: i < count ? (1 - local) * -.6 : 0,
                  child: Transform.scale(scale: .2 + .8 * pop, child: child),
                );
              },
              child: Icon(
                Icons.star_rounded,
                size: 28,
                color: i < count ? const Color(0xffffb800) : empty,
                shadows: i < count
                    ? const [
                        Shadow(
                          color: Color(0x66ff8a00),
                          blurRadius: 6,
                          offset: Offset(0, 2),
                        ),
                      ]
                    : null,
              ),
            ),
        ],
      ),
    );
  }
}

/// A diagonal band of light that crosses the child once, shortly after it
/// appears.
class ShineSweep extends StatelessWidget {
  const ShineSweep({required this.child, this.radius = 16, super.key});

  final Widget child;
  final double radius;

  @override
  Widget build(BuildContext context) {
    if (Motion.still(context)) return child;
    return Stack(
      children: [
        child,
        Positioned.fill(
          child: IgnorePointer(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(radius),
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: 1),
                duration: const Duration(milliseconds: 1400),
                builder: (context, t, _) {
                  final x = ((t - .3) / .7).clamp(0.0, 1.0);
                  if (x <= 0 || x >= 1) return const SizedBox.shrink();
                  return FractionalTranslation(
                    translation: Offset(-1.2 + 2.4 * x, 0),
                    child: Transform.rotate(
                      angle: .35,
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              Colors.white.withValues(alpha: 0),
                              Colors.white.withValues(alpha: .45),
                              Colors.white.withValues(alpha: 0),
                            ],
                            stops: const [.35, .5, .65],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ],
    );
  }
}
