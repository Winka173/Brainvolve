import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'candy_pieces.dart';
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
  void initState() {
    super.initState();
    CandyPieces.warm();
  }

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
  @override
  void paint(Canvas canvas, Size size) {
    // Pieces burst from the middle and fly past the card's edges (nothing
    // clips this painter), then fall back under gravity and fade.
    final random = math.Random(seed);
    final centre = size.center(Offset.zero);
    final reach = math.max(size.width, size.height) * .9 + 60;
    for (var i = 0; i < 26; i++) {
      final angle = -math.pi / 2 + (random.nextDouble() - .5) * math.pi * 1.6;
      final speed = reach * (.55 + random.nextDouble() * .6);
      final size = 13 + random.nextDouble() * 11;
      // They leave fast and hang before they fall.
      final out = 1 - math.pow(1 - t, 2.2).toDouble();
      CandyPieces.draw(
        canvas,
        i + seed,
        Offset(
          centre.dx + math.cos(angle) * speed * out,
          centre.dy + math.sin(angle) * speed * out + 300 * t * t,
        ),
        size,
        angle: (i.isEven ? 1 : -1) * (t * 7 + i),
        alpha: ((1 - t) / .3).clamp(0, 1),
      );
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
  var _tilt = Offset.zero;

  // While pressed the card also tilts toward the finger (at most about 6°),
  // giving it depth; on release it settles flat.
  void _track(PointerEvent event) {
    final box = context.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return;
    final local = box.globalToLocal(event.position);
    setState(() {
      _tilt = Offset(
        (local.dx / box.size.width - .5).clamp(-.5, .5),
        (local.dy / box.size.height - .5).clamp(-.5, .5),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final still = Motion.still(context);
    final tilt = _down && !still ? _tilt : Offset.zero;
    return Listener(
      onPointerDown: (e) {
        _down = true;
        _track(e);
      },
      onPointerMove: _track,
      onPointerUp: (_) => setState(() => _down = false),
      onPointerCancel: (_) => setState(() => _down = false),
      child: TweenAnimationBuilder<Offset>(
        tween: Tween(end: tilt),
        duration: Motion.of(context, MotionToken.fastSpatial),
        curve: Motion.curve(context, MotionToken.fastSpatial),
        builder: (context, t, child) => Transform(
          alignment: Alignment.center,
          transform: Matrix4.identity()
            ..setEntry(3, 2, .0012)
            ..rotateX(-t.dy * .2)
            ..rotateY(t.dx * .2),
          child: child,
        ),
        child: AnimatedScale(
          scale: _down && !still ? .97 : 1,
          duration: Motion.of(context, MotionToken.fastSpatial),
          curve: Motion.curve(context, MotionToken.fastSpatial),
          child: widget.child,
        ),
      ),
    );
  }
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

/// Swings like a hanging tag a few times when it first appears, then rests.
class Swing extends StatelessWidget {
  const Swing({super.key, required this.child, this.amount = .35});

  final Widget child;
  final double amount;

  @override
  Widget build(BuildContext context) {
    if (!Motion.celebrate(context)) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 1100),
      builder: (context, t, child) => Transform.rotate(
        alignment: Alignment.topCenter,
        angle: amount * math.sin(t * math.pi * 4) * (1 - t),
        child: child,
      ),
      child: child,
    );
  }
}

/// Pops up with an overshoot and a short shake when it first appears.
class PopShake extends StatelessWidget {
  const PopShake({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (Motion.still(context)) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 900),
      builder: (context, t, child) {
        final pop = t < .4 ? Curves.easeOutBack.transform(t / .4) : 1.0;
        final shake = t < .4
            ? 0.0
            : math.sin((t - .4) * math.pi * 8) * (1 - t) * .25;
        return Transform.translate(
          offset: Offset(0, -18 * math.sin(math.min(t / .4, 1) * math.pi)),
          child: Transform.rotate(
            angle: shake,
            child: Transform.scale(scale: .4 + .6 * pop, child: child),
          ),
        );
      },
      child: child,
    );
  }
}

/// Flies [child] in an arc from [from] (global position) to the centre of
/// [target], above everything, then calls [onArrive]. Skipped entirely when
/// celebrations are off; [onArrive] still runs.
void flyTo(
  BuildContext context, {
  required GlobalKey target,
  required Offset from,
  required Widget child,
  VoidCallback? onArrive,
  Duration duration = const Duration(milliseconds: 750),
}) {
  final overlay = Overlay.maybeOf(context, rootOverlay: true);
  final box = target.currentContext?.findRenderObject() as RenderBox?;
  if (overlay == null ||
      box == null ||
      !box.attached ||
      !Motion.celebrate(context)) {
    onArrive?.call();
    return;
  }
  final to = box.localToGlobal(box.size.center(Offset.zero));
  late OverlayEntry entry;
  entry = OverlayEntry(
    builder: (context) => TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: duration,
      curve: Curves.easeInOutCubic,
      onEnd: () {
        entry.remove();
        onArrive?.call();
      },
      builder: (context, t, child) {
        // Quadratic arc that rises above both points.
        final control = Offset(
          (from.dx + to.dx) / 2,
          math.min(from.dy, to.dy) - 120,
        );
        final a = Offset.lerp(from, control, t)!;
        final b = Offset.lerp(control, to, t)!;
        final p = Offset.lerp(a, b, t)!;
        final scale = 1 + .4 * math.sin(t * math.pi) - .3 * t;
        return Positioned(
          left: p.dx - 20,
          top: p.dy - 20,
          child: IgnorePointer(
            child: Transform.scale(scale: scale, child: child),
          ),
        );
      },
      child: SizedBox.square(dimension: 40, child: Center(child: child)),
    ),
  );
  overlay.insert(entry);
}

/// A number whose digits roll up (or down) like a mechanical counter when it
/// changes.
class RollingNumber extends StatelessWidget {
  const RollingNumber({super.key, required this.value, this.style});

  final int value;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final digits = '$value'.split('');
    return Semantics(
      label: '$value',
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final (i, d) in digits.indexed)
            ClipRect(
              child: AnimatedSwitcher(
                duration: Motion.of(context, MotionToken.fastSpatial),
                switchInCurve: Motion.curve(context, MotionToken.fastSpatial),
                transitionBuilder: (child, animation) {
                  final incoming = child.key == ValueKey('$i$d');
                  return SlideTransition(
                    position: Tween(
                      begin: Offset(0, incoming ? 1 : -1),
                      end: Offset.zero,
                    ).animate(animation),
                    child: child,
                  );
                },
                child: Text(
                  d,
                  key: ValueKey('$i$d'),
                  style: (style ?? const TextStyle()).copyWith(
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Scales up briefly whenever [trigger] changes, like a counter receiving
/// something.
class Bump extends StatelessWidget {
  const Bump({super.key, required this.trigger, required this.child});

  final Object trigger;
  final Widget child;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    key: ValueKey(trigger),
    tween: Tween(begin: Motion.still(context) ? 1 : 1.3, end: 1),
    duration: Motion.of(context, MotionToken.spatial),
    curve: Motion.curve(context, MotionToken.spatial),
    builder: (context, s, child) => Transform.scale(scale: s, child: child),
    child: child,
  );
}

/// An icon that turns by [turns] each time its button is pressed (the
/// press is seen through a pointer listener, so the button keeps its own
/// tap handling).
class SpinOnTap extends StatefulWidget {
  const SpinOnTap({super.key, required this.child, this.turns = .25});

  final Widget child;
  final double turns;

  @override
  State<SpinOnTap> createState() => _SpinOnTapState();
}

class _SpinOnTapState extends State<SpinOnTap> {
  var _taps = 0;

  @override
  Widget build(BuildContext context) => Listener(
    onPointerUp: (_) => setState(() => _taps++),
    child: AnimatedRotation(
      turns: Motion.still(context) ? 0 : _taps * widget.turns,
      duration: Motion.of(context, MotionToken.spatial),
      curve: Motion.curve(context, MotionToken.spatial),
      child: widget.child,
    ),
  );
}

/// A button icon that moves in the direction of its action while pressed:
/// play nudges forward, replay turns, share lifts.
enum NudgeKind { forward, turn, lift }

class NudgeIcon extends StatefulWidget {
  const NudgeIcon({super.key, required this.kind, required this.child});

  final NudgeKind kind;
  final Widget child;

  @override
  State<NudgeIcon> createState() => _NudgeIconState();
}

class _NudgeIconState extends State<NudgeIcon> {
  var _down = false;

  @override
  Widget build(BuildContext context) {
    final on = _down && !Motion.still(context);
    return Listener(
      onPointerDown: (_) => setState(() => _down = true),
      onPointerUp: (_) => setState(() => _down = false),
      onPointerCancel: (_) => setState(() => _down = false),
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: on ? 1 : 0),
        duration: Motion.of(context, MotionToken.fastSpatial),
        curve: Motion.curve(context, MotionToken.fastSpatial),
        builder: (context, t, child) => switch (widget.kind) {
          NudgeKind.forward => Transform.translate(
            offset: Offset(4 * t, 0),
            child: child,
          ),
          NudgeKind.turn => Transform.rotate(angle: -t * math.pi, child: child),
          NudgeKind.lift => Transform.translate(
            offset: Offset(0, -4 * t),
            child: child,
          ),
        },
        child: widget.child,
      ),
    );
  }
}

/// A settings icon that reacts when its switch changes: it pops and swaps
/// between its on and off forms.
class SwitchIcon extends StatelessWidget {
  const SwitchIcon({
    super.key,
    required this.on,
    required this.onIcon,
    required this.offIcon,
  });

  final bool on;
  final IconData onIcon;
  final IconData offIcon;

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
    duration: Motion.of(context, MotionToken.fastSpatial),
    transitionBuilder: (child, animation) => ScaleTransition(
      scale: Tween(begin: .3, end: 1.0).animate(
        CurvedAnimation(
          parent: animation,
          curve: Motion.curve(context, MotionToken.fastSpatial),
        ),
      ),
      child: RotationTransition(
        turns: Tween(begin: -.1, end: 0.0).animate(animation),
        child: child,
      ),
    ),
    child: Icon(on ? onIcon : offIcon, key: ValueKey(on)),
  );
}

/// Soft shapes behind a scrolling page that drift at half the scroll speed,
/// giving the page depth. Static when motion is reduced.
class ParallaxDecor extends StatelessWidget {
  const ParallaxDecor({super.key, required this.controller});

  final ScrollController controller;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return IgnorePointer(
      child: ExcludeSemantics(
        child: AnimatedBuilder(
          animation: controller,
          builder: (context, _) {
            final offset = controller.hasClients && !Motion.still(context)
                ? controller.offset
                : 0.0;
            return CustomPaint(
              painter: _DecorPainter(offset * .5, dark),
              size: Size.infinite,
            );
          },
        ),
      ),
    );
  }
}

class _DecorPainter extends CustomPainter {
  _DecorPainter(this.shift, this.dark);

  final double shift;
  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    final alpha = dark ? .10 : .16;
    final shapes = [
      (const Offset(.92, .10), 26.0, const Color(0xffffc800)),
      (const Offset(.06, .32), 18.0, const Color(0xff1cb0f6)),
      (const Offset(.88, .55), 14.0, const Color(0xffff4b4b)),
      (const Offset(.10, .78), 22.0, const Color(0xff58cc02)),
      (const Offset(.80, .95), 16.0, const Color(0xffce82ff)),
    ];
    for (final (at, r, color) in shapes) {
      final y = at.dy * size.height * 1.4 - shift;
      final wrapped = y % (size.height * 1.4);
      canvas.drawCircle(
        Offset(at.dx * size.width, wrapped),
        r,
        Paint()..color = color.withValues(alpha: alpha),
      );
    }
  }

  @override
  bool shouldRepaint(_DecorPainter old) =>
      old.shift != shift || old.dark != dark;
}

/// Drifts against the page's scrolling (up to 12 px) and springs back when
/// the scrolling stops, like something sitting loosely on the page.
class ScrollSway extends StatefulWidget {
  const ScrollSway({super.key, required this.child});

  final Widget child;

  @override
  State<ScrollSway> createState() => _ScrollSwayState();
}

class _ScrollSwayState extends State<ScrollSway>
    with SingleTickerProviderStateMixin {
  late final _sway = AnimationController.unbounded(vsync: this);
  ScrollPosition? _position;
  double? _last;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final position = Scrollable.maybeOf(context)?.position;
    if (position == _position) return;
    _position?.removeListener(_onScroll);
    _position = position?..addListener(_onScroll);
    _last = position?.pixels;
  }

  void _onScroll() {
    final position = _position;
    if (position == null || Motion.still(context)) return;
    final delta = position.pixels - (_last ?? position.pixels);
    _last = position.pixels;
    _sway.value = (_sway.value - delta * .35).clamp(-12, 12);
    _sway.animateWith(
      SpringSimulation(
        const SpringDescription(mass: 1, stiffness: 300, damping: 18),
        _sway.value,
        0,
        0,
      ),
    );
  }

  @override
  void dispose() {
    _position?.removeListener(_onScroll);
    _sway.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _sway,
    builder: (context, child) => Transform.translate(
      offset: Offset(0, _sway.value),
      child: Transform.rotate(angle: _sway.value * .01, child: child),
    ),
    child: widget.child,
  );
}

/// The picture of an empty page: it hops in once, two sparks of the icon jump
/// off it, and it rests within a second.
class ArrivingArt extends StatefulWidget {
  const ArrivingArt({super.key, required this.child});

  final Widget child;

  @override
  State<ArrivingArt> createState() => _ArrivingArtState();
}

class _ArrivingArtState extends State<ArrivingArt>
    with SingleTickerProviderStateMixin {
  late final _play = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 950),
  );
  bool _started = false;

  @override
  void initState() {
    super.initState();
    CandyPieces.warm();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started || !TickerMode.valuesOf(context).enabled) return;
    _started = true;
    if (Motion.still(context)) {
      _play.value = 1;
    } else {
      _play.forward();
    }
  }

  @override
  void dispose() {
    _play.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _play,
    child: widget.child,
    builder: (context, child) {
      final t = _play.value;
      final rise = Curves.elasticOut.transform((t / .9).clamp(0.0, 1.0));
      return CustomPaint(
        foregroundPainter: t <= 0 || t >= 1 ? null : _ArtSparks(t),
        child: Opacity(
          opacity: (t * 6).clamp(0.0, 1.0),
          child: Transform.scale(
            scale: .7 + .3 * rise,
            alignment: Alignment.bottomCenter,
            child: child,
          ),
        ),
      );
    },
  );
}

class _ArtSparks extends CustomPainter {
  const _ArtSparks(this.t);

  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    for (final (i, way) in const [-1.0, 1.0, -.55, .6].indexed) {
      final p = ((t - .18 - i * .05) / .6).clamp(0.0, 1.0);
      if (p <= 0 || p >= 1) continue;
      final out = 1 - (1 - p) * (1 - p);
      CandyPieces.draw(
        canvas,
        i.isEven ? 3 : 1,
        Offset(
          size.width / 2 + way * size.width * .55 * out,
          size.height * (.45 - .5 * out + .35 * p * p),
        ),
        size.shortestSide * (.12 + .03 * (i % 2)),
        angle: way * p * 2,
        alpha: (1 - p) / .35,
      );
    }
  }

  @override
  bool shouldRepaint(_ArtSparks old) => old.t != t;
}

/// Tells its [builder] how far this child of a sideways strip stands from
/// the middle of it, in widths of itself (0 in the middle, -1 one place to
/// the left). At reduced motion everything is in the middle.
class FromMiddle extends StatelessWidget {
  const FromMiddle({
    super.key,
    required this.controller,
    required this.start,
    required this.width,
    required this.step,
    required this.builder,
  });

  final ScrollController controller;

  /// Where the first child begins, how wide each is, and how far apart.
  final double start, width, step;
  final Widget Function(BuildContext context, double Function(int index) off)
  builder;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: controller,
    builder: (context, _) {
      final still = Motion.still(context);
      final ready =
          controller.hasClients &&
          controller.position.hasContentDimensions &&
          controller.position.hasViewportDimension;
      final middle = ready
          ? controller.offset + controller.position.viewportDimension / 2
          : start + width / 2;
      return builder(
        context,
        (index) =>
            still ? 0 : (start + index * step + width / 2 - middle) / step,
      );
    },
  );
}
