import 'dart:math' as math;
import 'package:flutter/material.dart';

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

  /// Games on the "Candy Pop" look (deep board, bright glossy candy tiles,
  /// springy presses). Prototype set; the owner reviews before rollout.
  static const candyPopGames = candyPopGameIds;

  @override
  Widget build(BuildContext context) {
    final base = Theme.of(context);
    final axis = skill ?? SkillAxis.logic;
    final c = axis.colors(base.brightness);
    final dark = base.brightness == Brightness.dark;
    final candy =
        candyPopGames.contains(GameSkillScope.gameOf(context)?.id) &&
        !MediaQuery.highContrastOf(context);
    final data = BoardSkinData(colors: c, dark: dark, candy: candy);
    final jelly = candyJelly(c);
    final face = candy
        ? jelly
        : dark
        ? Color.lerp(c.deep, const Color(0xff1b2030), .55)!
        : Color.lerp(c.glow, Colors.white, .9)!;
    final shape = WidgetStatePropertyAll<OutlinedBorder>(
      RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    );
    final outlined = ButtonStyle(
      backgroundColor: WidgetStateProperty.resolveWith(
        // Once graded, untouched options go neutral, so the right (and the
        // wrong) answer is the only colour left on the board.
        (states) => states.contains(WidgetState.disabled)
            ? (candy
                  ? Colors.white.withValues(alpha: .3)
                  : base.colorScheme.surfaceContainerHighest.withValues(
                      alpha: .55,
                    ))
            : face,
      ),
      foregroundColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.disabled)
            ? (candy ? Colors.white : c.ink.withValues(alpha: .38))
            : candy
            ? Colors.white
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
      minimumSize: WidgetStatePropertyAll(Size(48, candy ? 60 : 48)),
      elevation: candy ? const WidgetStatePropertyAll(0) : _lift,
      shadowColor: WidgetStatePropertyAll(c.glow.withValues(alpha: .5)),
      textStyle: WidgetStatePropertyAll(
        (candy ? base.textTheme.titleMedium : base.textTheme.labelLarge)
            ?.copyWith(fontWeight: FontWeight.w800),
      ),
      backgroundBuilder: (context, states, child) => candy
          ? CandySpring(
              states: states,
              child: CandyGloss(
                states: states,
                edge: c.deep,
                candy: true,
                child: child,
              ),
            )
          : CandyGloss(
              states: states,
              edge: c.deep,
              wash: c.glow,
              child: child,
            ),
      foregroundBuilder: candy ? null : _sink,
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
      backgroundBuilder: (context, states, child) => candy
          ? CandySpring(
              states: states,
              child: CandyGloss(
                states: states,
                edge: c.deep,
                strong: true,
                candy: true,
                child: child,
              ),
            )
          : CandyGloss(
              states: states,
              edge: c.deep,
              strong: true,
              child: child,
            ),
      foregroundBuilder: candy ? null : _sink,
    );
    // Inside a board, the "picked / right" container is a clear skill
    // colour rather than a pale lavender that blends into neutral tiles.
    final plain = base.colorScheme.copyWith(
      primaryContainer: dark
          ? Color.lerp(c.deep, c.glow, .28)
          : Color.lerp(c.glow, Colors.white, .55),
      onPrimaryContainer: dark ? Colors.white : c.deep,
      errorContainer: dark ? const Color(0xff7f1d1d) : const Color(0xfffecaca),
      onErrorContainer: dark ? Colors.white : const Color(0xff7f1d1d),
    );
    // Tiles keep light faces with dark ink (they are the candy); only text
    // and lines drawn straight on the deep board turn light.
    // Candy Pop: buttons are jelly sweets with white ink (button themes
    // resolve inside the board). Text on the board keeps the page's dark ink,
    // so the tray is a saturated colour light enough for it. Right and wrong
    // are deep green and deep red jellies with white ink.
    final scheme = candy
        ? plain.copyWith(
            primaryContainer: candyRight,
            onPrimaryContainer: Colors.white,
            errorContainer: candyWrong,
            onErrorContainer: Colors.white,
          )
        : plain;
    Widget content = Theme(
      data: base.copyWith(
        colorScheme: scheme,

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
    // No frame around the board: colour lives in the candy tiles, and
    // text keeps the page's own margins (a tray squeezed it on phones).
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

/// Candy Pop right and wrong jellies (white text reads at 4.5:1 or more).
const candyRight = Color(0xff2f7a00);
const candyWrong = Color(0xffc0392b);

/// The Candy Pop tray: the skill colour as saturated as it can be while the
/// page's dark [ink] still reads on it at 4.5:1.
Color candyTray(SkillColors c, Color ink, {double lift = 0}) {
  final li = ink.computeLuminance();
  // Dark ink: lighten towards white. Light ink (dark mode): deepen.
  final light = li > .4;
  for (var t = lift; t < 1; t += .05) {
    final colour = Color.lerp(c.glow, light ? Colors.black : Colors.white, t)!;
    final lc = colour.computeLuminance();
    final ratio = light ? (li + .05) / (lc + .05) : (lc + .05) / (li + .05);
    if (ratio >= 4.5) return colour;
  }
  return light ? Colors.black : Colors.white;
}

/// The jelly-sweet colour for Candy Pop tiles: the skill colour, deepened
/// just enough that white text on it reaches 4.5:1.
Color candyJelly(SkillColors c) {
  for (var t = .2; t < 1; t += .05) {
    final colour = Color.lerp(c.glow, c.deep, t)!;
    final l = colour.computeLuminance();
    if (1.05 / (l + .05) >= 4.5) return colour;
  }
  return c.deep;
}

/// White or near-black, whichever reads on a bright skill colour.
Color _onGlow(Color glow) =>
    glow.computeLuminance() > .45 ? const Color(0xff1f1300) : Colors.white;

final class BoardSkinData {
  const BoardSkinData({
    required this.colors,
    required this.dark,
    this.candy = false,
  });
  final SkillColors colors;
  final bool dark;

  /// The "Candy Pop" look: deep board, bright candy tiles.
  final bool candy;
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
    this.candy = false,
    this.wash,
    this.child,
    super.key,
  });

  /// Candy Pop: a thick coloured ledge and a big oval shine.
  final bool candy;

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
      candy: candy,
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
    this.candy = false,
    this.wash,
  });

  final bool candy;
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
    if (candy) {
      _candy(canvas, size, rect, r);
      canvas.restore();
      return;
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

  /// A hard-candy sweet: thick ledge in the board colour, an inner rim and a
  /// big soft oval of light across the top.
  void _candy(Canvas canvas, Size size, Rect rect, RRect r) {
    final ledge = pressed ? 2.0 : 6.0;
    canvas.drawRect(
      Rect.fromLTRB(0, size.height - ledge, size.width, size.height),
      Paint()..color = edge.withValues(alpha: disabled ? .18 : .55),
    );
    canvas.drawRRect(
      r.deflate(1.5),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = Colors.white.withValues(alpha: disabled ? .2 : .7),
    );
    if (disabled) return;
    final shine = Rect.fromLTWH(
      size.width * .08,
      size.height * .06,
      size.width * .84,
      size.height * .38,
    );
    canvas.drawOval(
      shine,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.white.withValues(alpha: hovered ? .95 : .8),
            Colors.white.withValues(alpha: 0),
          ],
        ).createShader(shine),
    );
  }

  @override
  bool shouldRepaint(_GlossPainter old) =>
      old.candy != candy ||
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
    this.candy = false,
    super.key,
  });

  /// Candy Pop: a deep, saturated board so bright candy tiles pop.
  final bool candy;

  /// Picks the tray's motif: each skill family has its own.
  final SkillAxis skill;
  final SkillColors colors;
  final bool dark;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final ink = Theme.of(context).colorScheme.onSurface;
    final top = candy
        ? candyTray(colors, ink, lift: .2)
        : dark
        ? Color.lerp(colors.deep, const Color(0xff11141c), .45)!
        : Color.lerp(colors.glow, Colors.white, .93)!;
    final bottom = candy
        ? candyTray(colors, ink)
        : dark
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
          candy
              ? Colors.white.withValues(alpha: .09)
              : colors.glow.withValues(alpha: dark ? .08 : .11),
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
    // A plain, chunky heading in the skill colour: no box around it.
    return Padding(
      padding: const EdgeInsets.only(top: 4, bottom: 2),
      child: Text(
        label,
        style: Theme.of(context).textTheme.headlineSmall?.copyWith(
          color: data.dark ? Color.lerp(c.glow, Colors.white, .35) : c.deep,
          fontWeight: FontWeight.w800,
          height: 1.15,
        ),
      ),
    );
  }
}

/// A candy that squashes while pressed and springs back past its size when
/// released, then settles; hovering lifts it a little. All finite.
class CandySpring extends StatefulWidget {
  const CandySpring({required this.states, required this.child, super.key});

  final Set<WidgetState> states;
  final Widget? child;

  @override
  State<CandySpring> createState() => _CandySpringState();
}

class _CandySpringState extends State<CandySpring> {
  var _wasPressed = false;
  var _release = 0;

  @override
  void didUpdateWidget(CandySpring old) {
    super.didUpdateWidget(old);
    final pressed = widget.states.contains(WidgetState.pressed);
    if (_wasPressed && !pressed) _release++;
    _wasPressed = pressed;
  }

  @override
  Widget build(BuildContext context) {
    final child = widget.child ?? const SizedBox.shrink();
    if (Motion.still(context) || widget.states.contains(WidgetState.disabled)) {
      return child;
    }
    final pressed = widget.states.contains(WidgetState.pressed);
    final hovered = widget.states.contains(WidgetState.hovered);
    if (pressed) {
      return TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: const Duration(milliseconds: 90),
        curve: Curves.easeOut,
        builder: (context, t, c) => Transform(
          alignment: Alignment.bottomCenter,
          transform: Matrix4.diagonal3Values(1 + .05 * t, 1 - .08 * t, 1),
          child: c,
        ),
        child: child,
      );
    }
    return TweenAnimationBuilder<double>(
      key: ValueKey(_release),
      tween: Tween(begin: _release == 0 ? 1 : 0, end: 1),
      duration: const Duration(milliseconds: 420),
      builder: (context, t, c) {
        // Damped spring: overshoot tall, then a smaller squash, then rest.
        final wobble = math.sin(t * math.pi * 3) * (1 - t);
        return Transform.translate(
          offset: Offset(0, hovered ? -2 : 0),
          child: Transform(
            alignment: Alignment.bottomCenter,
            transform: Matrix4.diagonal3Values(
              1 - .05 * wobble,
              1 + .08 * wobble,
              1,
            ),
            child: c,
          ),
        );
      },
      child: child,
    );
  }
}

/// Candy Pop play background: the whole screen in the skill colour (light
/// enough for the page's dark text) with the family's motif, so the board
/// needs no frame of its own.
class CandyBackdrop extends StatelessWidget {
  const CandyBackdrop({required this.skill, required this.child, super.key});

  final SkillAxis skill;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = skill.colors(theme.brightness);
    final ink = theme.colorScheme.onSurface;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [candyTray(c, ink, lift: .25), candyTray(c, ink)],
        ),
      ),
      child: CustomPaint(
        painter: _SkillPattern(
          skill,
          (theme.brightness == Brightness.dark ? Colors.white : c.deep)
              .withValues(alpha: .07),
        ),
        child: child,
      ),
    );
  }
}
