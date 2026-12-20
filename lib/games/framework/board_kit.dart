import 'dart:async';
import 'dart:math' as math;

import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../core/audio/feedback_audio.dart';
import '../../core/design/motion.dart';
import '../../core/design/skill_palette.dart';
import 'game_definition.dart';
import 'play_effects.dart';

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
    this.feel = false,
    super.key,
  });

  final Widget child;
  final SkillAxis? skill;
  final bool tray;

  /// Adds answer effects driven by FeedbackAudio.outcome (custom screens).
  final bool feel;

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
    if (feel) content = FeelLayer(color: c.glow, child: content);
    if (tray) {
      content = BoardTray(colors: c, dark: dark, skill: axis, child: content);
    }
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
    this.skill = SkillAxis.logic,
    super.key,
  });

  /// Picks the tray's motif: each skill family has its own.
  final SkillAxis skill;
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
        painter: _SkillPattern(
          skill,
          colors.glow.withValues(alpha: dark ? .08 : .11),
        ),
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

/// A faint repeating motif per skill family: stars for memory, plus signs
/// for maths, rings for attention, cubes for spatial, sparks for speed,
/// tiles for language, dots for problem solving, triangles for patterns,
/// waves for multitasking and a dotted grid for logic.
class _SkillPattern extends CustomPainter {
  const _SkillPattern(this.skill, this.color);

  final SkillAxis skill;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final fill = Paint()..color = color;
    final line = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round;
    canvas.save();
    canvas.clipRRect(
      RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(24)),
    );
    const step = 26.0;
    var row = 0;
    for (var y = step / 2; y < size.height; y += step, row++) {
      final shift = row.isEven ? 0.0 : step / 2;
      for (var x = step / 2 + shift; x < size.width; x += step) {
        final c = Offset(x, y);
        switch (skill) {
          case SkillAxis.memory:
            final path = Path();
            for (var i = 0; i < 8; i++) {
              final a = i * math.pi / 4;
              final r = i.isEven ? 4.0 : 1.4;
              final p = c + Offset(math.cos(a), math.sin(a)) * r;
              i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
            }
            canvas.drawPath(path..close(), fill);
          case SkillAxis.math:
            canvas.drawLine(
              c - const Offset(3.5, 0),
              c + const Offset(3.5, 0),
              line,
            );
            if (row.isEven) {
              canvas.drawLine(
                c - const Offset(0, 3.5),
                c + const Offset(0, 3.5),
                line,
              );
            }
          case SkillAxis.attention:
            canvas.drawCircle(c, 4, line);
            canvas.drawCircle(c, 1.2, fill);
          case SkillAxis.spatial:
            final path = Path()
              ..moveTo(c.dx, c.dy - 4.5)
              ..lineTo(c.dx + 4, c.dy - 2.2)
              ..lineTo(c.dx + 4, c.dy + 2.2)
              ..lineTo(c.dx, c.dy + 4.5)
              ..lineTo(c.dx - 4, c.dy + 2.2)
              ..lineTo(c.dx - 4, c.dy - 2.2)
              ..close()
              ..moveTo(c.dx, c.dy)
              ..lineTo(c.dx, c.dy + 4.5)
              ..moveTo(c.dx, c.dy)
              ..lineTo(c.dx - 4, c.dy - 2.2)
              ..moveTo(c.dx, c.dy)
              ..lineTo(c.dx + 4, c.dy - 2.2);
            canvas.drawPath(path, line..strokeWidth = 1);
          case SkillAxis.speed:
            final path = Path()
              ..moveTo(c.dx + 1.5, c.dy - 5)
              ..lineTo(c.dx - 2, c.dy + .5)
              ..lineTo(c.dx + 1, c.dy + .5)
              ..lineTo(c.dx - 1.5, c.dy + 5);
            canvas.drawPath(path, line);
          case SkillAxis.language:
            canvas.drawRRect(
              RRect.fromRectAndRadius(
                Rect.fromCenter(center: c, width: 7, height: 8),
                const Radius.circular(2),
              ),
              line..strokeWidth = 1.1,
            );
          case SkillAxis.problemSolving:
            canvas.drawCircle(c, row.isEven ? 2.6 : 1.5, fill);
          case SkillAxis.patterns:
            final up = (x ~/ step + row).isEven;
            final path = Path()
              ..moveTo(c.dx, c.dy + (up ? -3.5 : 3.5))
              ..lineTo(c.dx + 4, c.dy + (up ? 3 : -3))
              ..lineTo(c.dx - 4, c.dy + (up ? 3 : -3))
              ..close();
            canvas.drawPath(path, fill);
          case SkillAxis.multitasking:
            final path = Path()..moveTo(c.dx - 6, c.dy);
            path.quadraticBezierTo(c.dx - 3, c.dy - 3, c.dx, c.dy);
            path.quadraticBezierTo(c.dx + 3, c.dy + 3, c.dx + 6, c.dy);
            canvas.drawPath(path, line);
          case SkillAxis.logic:
            canvas.drawCircle(c, 1.6, fill);
        }
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_SkillPattern old) =>
      old.color != color || old.skill != skill;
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
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          for (var i = 0; i < count; i++)
            // Finished rounds carry a tick or a cross as well as a colour,
            // so they read without colour vision.
            AnimatedContainer(
              duration: still
                  ? Duration.zero
                  : const Duration(milliseconds: 260),
              curve: Curves.easeOutBack,
              width: i == round ? 22 : (results[i] != null ? 15 : 9),
              height: results[i] != null ? 15 : 9,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                color: switch (results[i]) {
                  true => const Color(0xff16a34a),
                  false => const Color(0xffdc2626),
                  null => i == round ? glow : Colors.transparent,
                },
                border: Border.all(
                  color: results[i] == null && i != round
                      ? outline
                      : Colors.transparent,
                  width: 1.5,
                ),
              ),
              child: switch (results[i]) {
                true => const Icon(
                  Icons.check_rounded,
                  size: 11,
                  color: Colors.white,
                ),
                false => const Icon(
                  Icons.close_rounded,
                  size: 11,
                  color: Colors.white,
                ),
                null => null,
              },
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

/// A slim gradient progress bar with a label (and an optional par on the
/// right) for puzzle boards; it eases to each new value.
class PuzzleProgressBar extends StatelessWidget {
  const PuzzleProgressBar({
    required this.value,
    required this.label,
    this.trailing,
    super.key,
  });

  final double value;
  final String label;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final glow =
        GameSkillScope.maybeOf(context)?.colors(theme.brightness).glow ??
        theme.colorScheme.primary;
    return Semantics(
      label: [label, ?trailing].join(', '),
      excludeSemantics: true,
      child: Row(
        children: [
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(5),
              child: SizedBox(
                height: 8,
                child: TweenAnimationBuilder<double>(
                  tween: Tween(end: value.clamp(0.0, 1.0)),
                  duration: Motion.still(context)
                      ? Duration.zero
                      : const Duration(milliseconds: 320),
                  curve: Curves.easeOutCubic,
                  builder: (context, v, _) => Stack(
                    children: [
                      Positioned.fill(
                        child: ColoredBox(color: glow.withValues(alpha: .15)),
                      ),
                      FractionallySizedBox(
                        widthFactor: v,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                glow,
                                Color.lerp(glow, const Color(0xffffd54a), .5)!,
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(label, style: theme.textTheme.labelMedium),
          if (trailing case final text?) ...[
            const SizedBox(width: 8),
            Text(
              text,
              style: theme.textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
