import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../core/design/motion.dart';
import '../../core/design/skill_palette.dart';
import 'game_definition.dart';

/// The "candy" skin every shared game board wears. It works by theme, so the
/// ~130 boards built from Material buttons and chips change without being
/// edited one by one:
///
/// - outlined and filled buttons get a glossy top, a thick bottom lip and a
///   coloured drop shadow drawn *over* whatever background colour the board
///   chose, so right/wrong state colours chosen per game stay readable;
/// - a pressed button sinks onto its lip;
/// - chips become rounded pills in the skill colours;
/// - [ChoiceHeading]s inside the board render as a coloured prompt card;
/// - the board sits on a rounded tray with a faint skill pattern.
class BoardSkin extends StatelessWidget {
  const BoardSkin({
    required this.child,
    this.skill,
    this.tray = true,
    super.key,
  });

  final Widget child;
  final SkillAxis? skill;
  final bool tray;

  /// True below a [BoardSkin]; headings use it to switch to prompt cards.
  static BoardSkinData? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_BoardScope>()?.data;

  @override
  Widget build(BuildContext context) {
    final base = Theme.of(context);
    final axis = skill ?? SkillAxis.logic;
    final c = axis.colors(base.brightness);
    final dark = base.brightness == Brightness.dark;
    final data = BoardSkinData(colors: c, dark: dark);
    final face = dark
        ? Color.lerp(c.deep, const Color(0xff1b2030), .55)!
        : Color.lerp(c.glow, Colors.white, .9)!;
    final shape = WidgetStatePropertyAll<OutlinedBorder>(
      RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    );
    final outlined = ButtonStyle(
      backgroundColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.disabled)
            ? face.withValues(alpha: .45)
            : face,
      ),
      foregroundColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.disabled)
            ? c.ink.withValues(alpha: .38)
            : c.ink,
      ),
      side: WidgetStateProperty.resolveWith(
        (states) => BorderSide(
          color: states.contains(WidgetState.disabled)
              ? c.glow.withValues(alpha: .25)
              : c.glow.withValues(alpha: .55),
          width: 1.5,
        ),
      ),
      shape: shape,
      minimumSize: const WidgetStatePropertyAll(Size(48, 48)),
      elevation: _lift,
      shadowColor: WidgetStatePropertyAll(c.glow.withValues(alpha: .5)),
      textStyle: WidgetStatePropertyAll(
        base.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700),
      ),
      backgroundBuilder: (context, states, child) =>
          CandyGloss(states: states, edge: c.deep, wash: c.glow, child: child),
      foregroundBuilder: _sink,
    );
    final filled = ButtonStyle(
      backgroundColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.disabled)
            ? c.glow.withValues(alpha: .28)
            : c.glow,
      ),
      foregroundColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.disabled)
            ? c.ink.withValues(alpha: .6)
            : _onGlow(c.glow),
      ),
      shape: shape,
      minimumSize: const WidgetStatePropertyAll(Size(48, 50)),
      elevation: _lift,
      shadowColor: WidgetStatePropertyAll(c.deep.withValues(alpha: .6)),
      textStyle: WidgetStatePropertyAll(
        base.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w800),
      ),
      backgroundBuilder: (context, states, child) =>
          CandyGloss(states: states, edge: c.deep, strong: true, child: child),
      foregroundBuilder: _sink,
    );
    Widget content = Theme(
      data: base.copyWith(
        outlinedButtonTheme: OutlinedButtonThemeData(style: outlined),
        filledButtonTheme: FilledButtonThemeData(style: filled),
        chipTheme: base.chipTheme.copyWith(
          backgroundColor: face,
          selectedColor: c.glow,
          disabledColor: face.withValues(alpha: .6),
          side: BorderSide(color: c.glow.withValues(alpha: .5)),
          shape: const StadiumBorder(),
          labelStyle: base.textTheme.labelLarge?.copyWith(
            color: c.ink,
            fontWeight: FontWeight.w700,
          ),
          secondaryLabelStyle: base.textTheme.labelLarge?.copyWith(
            color: _onGlow(c.glow),
            fontWeight: FontWeight.w800,
          ),
          checkmarkColor: _onGlow(c.glow),
        ),
      ),
      child: _BoardScope(data: data, child: child),
    );
    if (tray) content = BoardTray(colors: c, dark: dark, child: content);
    return content;
  }

  static final _lift = WidgetStateProperty.resolveWith<double>(
    (states) =>
        states.contains(WidgetState.disabled) ||
            states.contains(WidgetState.pressed)
        ? 0
        : 3,
  );

  static Widget _sink(
    BuildContext context,
    Set<WidgetState> states,
    Widget? child,
  ) {
    final down =
        states.contains(WidgetState.pressed) &&
        !states.contains(WidgetState.disabled);
    return Transform.translate(offset: Offset(0, down ? 2 : -1), child: child);
  }
}

/// White or near-black, whichever reads on a bright skill colour.
Color _onGlow(Color glow) =>
    glow.computeLuminance() > .45 ? const Color(0xff1f1300) : Colors.white;

final class BoardSkinData {
  const BoardSkinData({required this.colors, required this.dark});
  final SkillColors colors;
  final bool dark;
}

class _BoardScope extends InheritedWidget {
  const _BoardScope({required this.data, required super.child});
  final BoardSkinData data;

  @override
  bool updateShouldNotify(_BoardScope old) => old.data != data;
}

/// Gloss, lip and shine painted over a button's own background colour, so
/// any colour the game chose (including right/wrong states) shows through.
class CandyGloss extends StatelessWidget {
  const CandyGloss({
    required this.states,
    required this.edge,
    this.strong = false,
    this.wash,
    this.child,
    super.key,
  });

  /// A faint skill tint over enabled buttons, so neutral faces chosen by a
  /// game still read as part of the coloured board. Off once graded
  /// (disabled), so right/wrong colours stay pure.
  final Color? wash;

  final Set<WidgetState> states;
  final Color edge;
  final bool strong;
  final Widget? child;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _GlossPainter(
      pressed: states.contains(WidgetState.pressed),
      disabled: states.contains(WidgetState.disabled),
      hovered: states.contains(WidgetState.hovered),
      edge: edge,
      strong: strong,
      wash: wash,
    ),
    child: child,
  );
}

class _GlossPainter extends CustomPainter {
  const _GlossPainter({
    required this.pressed,
    required this.disabled,
    required this.hovered,
    required this.edge,
    required this.strong,
    this.wash,
  });

  final Color? wash;

  final bool pressed;
  final bool disabled;
  final bool hovered;
  final Color edge;
  final bool strong;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final rect = Offset.zero & size;
    final radius = Radius.circular(math.min(16, size.shortestSide / 2));
    final r = RRect.fromRectAndRadius(rect, radius);
    canvas.save();
    canvas.clipRRect(r);
    if (wash case final tint? when !disabled) {
      canvas.drawRect(rect, Paint()..color = tint.withValues(alpha: .1));
    }
    // Bottom lip: a darker band the face appears to stand on.
    final lip = pressed ? 1.5 : 4.0;
    canvas.drawRect(
      Rect.fromLTRB(0, size.height - lip, size.width, size.height),
      Paint()..color = edge.withValues(alpha: disabled ? .10 : .28),
    );
    // Glossy top half.
    final top = Rect.fromLTRB(0, 0, size.width, size.height * .55);
    canvas.drawRect(
      top,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.white.withValues(
              alpha: disabled ? .10 : (strong ? .38 : .55),
            ),
            Colors.white.withValues(alpha: 0),
          ],
        ).createShader(top),
    );
    // Small specular highlight in the top-left corner.
    if (!disabled && size.width > 40) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(8, 5, math.min(26, size.width * .2), 5),
          const Radius.circular(3),
        ),
        Paint()..color = Colors.white.withValues(alpha: strong ? .55 : .8),
      );
    }
    if (hovered && !disabled) {
      canvas.drawRect(
        rect,
        Paint()..color = Colors.white.withValues(alpha: .08),
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_GlossPainter old) =>
      old.pressed != pressed ||
      old.disabled != disabled ||
      old.hovered != hovered ||
      old.edge != edge ||
      old.strong != strong ||
      old.wash != wash;
}

/// The rounded tray a board sits on: a soft gradient in the skill tint, a
/// faint dot pattern and a coloured shadow.
class BoardTray extends StatelessWidget {
  const BoardTray({
    required this.colors,
    required this.dark,
    required this.child,
    super.key,
  });

  final SkillColors colors;
  final bool dark;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final top = dark
        ? Color.lerp(colors.deep, const Color(0xff11141c), .45)!
        : Color.lerp(colors.glow, Colors.white, .93)!;
    final bottom = dark
        ? Color.lerp(colors.deep, const Color(0xff0b0d12), .7)!
        : Color.lerp(colors.glow, Colors.white, .82)!;
    // A still pool of light at the top left gives the tray some depth.
    // (No moving light: long decorative motion would overlap the timed
    // exposure of memory boards.)
    return DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: RadialGradient(
          center: const Alignment(-.8, -.9),
          radius: .9,
          colors: [
            Colors.white.withValues(alpha: dark ? .05 : .2),
            Colors.white.withValues(alpha: 0),
          ],
        ),
      ),
      child: _trayBody(top, bottom),
    );
  }

  Widget _trayBody(Color top, Color bottom) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [top, bottom],
        ),
        border: Border.all(color: colors.glow.withValues(alpha: .22)),
        boxShadow: [
          BoxShadow(
            color: colors.glow.withValues(alpha: dark ? .18 : .22),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: CustomPaint(
        painter: _DotPattern(colors.glow.withValues(alpha: dark ? .07 : .09)),
        // Narrow phones and large text keep nearly all the width.
        child: LayoutBuilder(
          builder: (context, constraints) => Padding(
            padding: EdgeInsets.all(constraints.maxWidth < 380 ? 3 : 10),
            child: child,
          ),
        ),
      ),
    );
  }
}

class _DotPattern extends CustomPainter {
  const _DotPattern(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    canvas.save();
    canvas.clipRRect(
      RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(24)),
    );
    for (var y = 9.0; y < size.height; y += 18) {
      final shift = (y ~/ 18).isEven ? 0.0 : 9.0;
      for (var x = 9.0 + shift; x < size.width; x += 18) {
        canvas.drawCircle(Offset(x, y), 1.6, paint);
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_DotPattern old) => old.color != color;
}

/// The question inside a board, as a coloured card: deep skill colour with
/// white bold text, so the prompt is the brightest thing on screen.
class PromptCard extends StatelessWidget {
  const PromptCard({required this.label, required this.data, super.key});

  final String label;
  final BoardSkinData data;

  @override
  Widget build(BuildContext context) {
    final c = data.colors;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [c.deep, Color.lerp(c.deep, c.glow, .5)!],
        ),
        boxShadow: [
          BoxShadow(
            color: c.deep.withValues(alpha: .28),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.titleLarge?.copyWith(
          color: Colors.white,
          fontWeight: FontWeight.w800,
          height: 1.2,
        ),
      ),
    );
  }
}

/// One dot per round: finished rounds fill green or red, the current one is
/// a wider skill-coloured pill, the rest are hollow. Decoration only; the
/// "Round x of y" text stays for screen readers and tests.
class RoundDots extends StatelessWidget {
  const RoundDots({
    required this.round,
    required this.count,
    required this.results,
    super.key,
  });

  final int round;
  final int count;
  final Map<int, bool> results;

  @override
  Widget build(BuildContext context) {
    if (count <= 1 || count > 40) return const SizedBox.shrink();
    final glow =
        GameSkillScope.maybeOf(
          context,
        )?.colors(Theme.of(context).brightness).glow ??
        Theme.of(context).colorScheme.primary;
    final outline = Theme.of(context).colorScheme.outlineVariant;
    final still = Motion.still(context);
    return ExcludeSemantics(
      child: Wrap(
        spacing: 4,
        runSpacing: 4,
        children: [
          for (var i = 0; i < count; i++)
            AnimatedContainer(
              duration: still
                  ? Duration.zero
                  : const Duration(milliseconds: 260),
              curve: Curves.easeOutBack,
              width: i == round ? 22 : 9,
              height: 9,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(5),
                color: switch (results[i]) {
                  true => const Color(0xff22c55e),
                  false => const Color(0xffef4444),
                  null => i == round ? glow : Colors.transparent,
                },
                border: Border.all(
                  color: results[i] == null && i != round
                      ? outline
                      : Colors.transparent,
                  width: 1.5,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Right answers so far, as a small pill that bumps each time orbs land.
class ScorePill extends StatelessWidget {
  const ScorePill({required this.count, required this.bumps, super.key});

  final int count;
  final ValueListenable<int> bumps;

  @override
  Widget build(BuildContext context) {
    final skill = GameSkillScope.maybeOf(
      context,
    )?.colors(Theme.of(context).brightness);
    final glow = skill?.glow ?? Theme.of(context).colorScheme.primary;
    return ValueListenableBuilder<int>(
      valueListenable: bumps,
      builder: (context, bump, child) => TweenAnimationBuilder<double>(
        key: ValueKey(bump),
        tween: Tween(begin: bump == 0 ? 1 : 1.3, end: 1),
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeOutBack,
        builder: (context, scale, child) =>
            Transform.scale(scale: scale, child: child),
        child: child,
      ),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          color: glow.withValues(alpha: .16),
          border: Border.all(color: glow.withValues(alpha: .5)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.check_circle_rounded, size: 16, color: glow),
            const SizedBox(width: 4),
            Text(
              '$count',
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w900,
                color: skill?.ink,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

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
class ResultStars extends StatelessWidget {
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
  Widget build(BuildContext context) {
    final count = earned(points);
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
