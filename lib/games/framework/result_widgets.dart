import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import '../../core/audio/feedback_audio.dart';
import '../../core/design/motion.dart';
import '../../core/design/skill_palette.dart';

/// A ring that fills to the score in a gradient arc, once.
class ScoreRing extends StatelessWidget {
  const ScoreRing({
    required this.points,
    required this.color,
    this.size = 64,
    super.key,
  });

  final int points;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    final still = Motion.still(context);
    final track = Theme.of(context).colorScheme.surfaceContainerHighest;
    return ExcludeSemantics(
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: still ? points / 100 : 0, end: points / 100),
        duration: still ? Duration.zero : const Duration(milliseconds: 900),
        curve: Curves.easeOutCubic,
        builder: (context, value, _) => SizedBox.square(
          dimension: size,
          child: CustomPaint(
            painter: _RingPainter(value: value, color: color, track: track),
            child: Center(
              child: Text(
                '${(value * 100).round()}',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w900,
                  color: color,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  const _RingPainter({
    required this.value,
    required this.color,
    required this.track,
  });

  final double value;
  final Color color;
  final Color track;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 7.0;
    final rect = (Offset.zero & size).deflate(stroke / 2);
    canvas.drawArc(
      rect,
      0,
      math.pi * 2,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..color = track,
    );
    if (value <= 0) return;
    canvas.drawArc(
      rect,
      -math.pi / 2,
      math.pi * 2 * value.clamp(0.0, 1.0),
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round
        ..shader = SweepGradient(
          startAngle: -math.pi / 2,
          endAngle: math.pi * 1.5,
          colors: [const Color(0xffffc800), color, color],
          transform: const GradientRotation(-math.pi / 2),
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.value != value;
}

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

/// Glows once around its child after a short pause, as an invitation.
class InviteGlow extends StatelessWidget {
  const InviteGlow({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (Motion.still(context)) return child;
    final glow =
        GameSkillScope.maybeOf(
          context,
        )?.colors(Theme.of(context).brightness).glow ??
        Theme.of(context).colorScheme.primary;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 2200),
      builder: (context, t, child) {
        final local = ((t - .55) / .45).clamp(0.0, 1.0);
        final pulse = math.sin(local * math.pi);
        return DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              if (pulse > 0)
                BoxShadow(
                  color: glow.withValues(alpha: .55 * pulse),
                  blurRadius: 18 * pulse,
                  spreadRadius: 2 * pulse,
                ),
            ],
          ),
          child: child,
        );
      },
      child: child,
    );
  }
}

/// A word laid out as wooden letter tiles that pop in one after another,
/// green-tinted when right and amber when it is the answer to learn.
class LetterTiles extends StatelessWidget {
  const LetterTiles({required this.word, required this.correct, super.key});

  final String word;
  final bool correct;

  @override
  Widget build(BuildContext context) {
    final letters = word.characters.toList();
    final still = Motion.still(context);
    final edge = correct ? const Color(0xff15803d) : const Color(0xffb45309);
    return ExcludeSemantics(
      child: Wrap(
        spacing: 4,
        runSpacing: 4,
        children: [
          for (final (i, letter) in letters.indexed)
            if (letter.trim().isEmpty)
              const SizedBox(width: 10)
            else
              TweenAnimationBuilder<double>(
                tween: Tween(begin: still ? 1 : 0, end: 1),
                duration: Duration(
                  milliseconds: still ? 0 : 260 + 50 * math.min(i, 14),
                ),
                builder: (context, t, child) {
                  final local =
                      ((t * (260 + 50 * math.min(i, 14)) -
                                  50 * math.min(i, 14)) /
                              260)
                          .clamp(0.0, 1.0);
                  return Transform.translate(
                    offset: Offset(0, -10 * (1 - local)),
                    child: Transform.scale(
                      scale: Curves.easeOutBack.transform(local),
                      child: child,
                    ),
                  );
                },
                child: Container(
                  width: 30,
                  height: 34,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(7),
                    gradient: const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0xfffbe3b8), Color(0xffe9c07a)],
                    ),
                    border: Border(bottom: BorderSide(color: edge, width: 3)),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x33000000),
                        blurRadius: 3,
                        offset: Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Text(
                    letter.toUpperCase(),
                    style: const TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 17,
                      color: Color(0xff5b3a12),
                    ),
                  ),
                ),
              ),
        ],
      ),
    );
  }
}

/// Pops its child in with a little overshoot each time its key changes
/// (a new question, a new cue). Short, so timed boards are unaffected.
class PopIn extends StatelessWidget {
  const PopIn({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (Motion.still(context)) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 360),
      curve: Curves.easeOutBack,
      builder: (context, t, child) => Transform.scale(
        scale: .7 + .3 * t,
        child: Opacity(opacity: t.clamp(0.0, 1.0), child: child),
      ),
      child: child,
    );
  }
}

/// A GLSL aurora (shaders/aurora.frag) drifting once over a card. Loads
/// lazily; when shaders are unavailable (some test hosts) nothing is drawn.
class AuroraOverlay extends StatefulWidget {
  const AuroraOverlay({required this.color, super.key});

  final Color color;

  static Future<ui.FragmentProgram?>? _program;

  @override
  State<AuroraOverlay> createState() => _AuroraOverlayState();
}

class _AuroraOverlayState extends State<AuroraOverlay> {
  ui.FragmentProgram? _loaded;

  @override
  void initState() {
    super.initState();
    AuroraOverlay._program ??= ui.FragmentProgram.fromAsset(
      'shaders/aurora.frag',
    ).then<ui.FragmentProgram?>((p) => p, onError: (_) => null);
    AuroraOverlay._program!.then((program) {
      if (mounted && program != null) setState(() => _loaded = program);
    });
  }

  @override
  Widget build(BuildContext context) {
    final program = _loaded;
    if (program == null || Motion.still(context)) {
      return const SizedBox.shrink();
    }
    return IgnorePointer(
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: const Duration(milliseconds: 2600),
        builder: (context, t, _) => CustomPaint(
          size: Size.infinite,
          painter: _AuroraPainter(
            shader: program.fragmentShader(),
            time: t * 3,
            fade: math.sin(t * math.pi),
            color: widget.color,
          ),
        ),
      ),
    );
  }
}

class _AuroraPainter extends CustomPainter {
  _AuroraPainter({
    required this.shader,
    required this.time,
    required this.fade,
    required this.color,
  });

  final ui.FragmentShader shader;
  final double time;
  final double fade;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty || fade <= 0) return;
    shader
      ..setFloat(0, size.width)
      ..setFloat(1, size.height)
      ..setFloat(2, time)
      ..setFloat(3, color.r)
      ..setFloat(4, color.g)
      ..setFloat(5, color.b)
      ..setFloat(6, .55 * fade);
    canvas.drawRect(Offset.zero & size, Paint()..shader = shader);
  }

  @override
  bool shouldRepaint(_AuroraPainter old) => old.time != time;
}

/// Beats a few times to point at the blank to fill, then rests.
class BlankPulse extends StatelessWidget {
  const BlankPulse({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (Motion.still(context)) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 900),
      builder: (context, t, child) => Transform.scale(
        scale: 1 + .22 * math.sin(t * math.pi * 3).abs() * (1 - t),
        child: child,
      ),
      child: child,
    );
  }
}
