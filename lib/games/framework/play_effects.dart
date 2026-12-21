import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/audio/feedback_audio.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../core/design/motion.dart';

/// One-shot effects drawn where the player touched the board. Each plays
/// once and removes itself; none runs on its own clock.

/// Rings, sparks and a "+1" from the touch point on a right answer; a red
/// ring and short cracks on a wrong one.
class TouchBurst extends StatefulWidget {
  const TouchBurst({
    required this.origin,
    required this.color,
    required this.correct,
    required this.strength,
    super.key,
  });

  final Offset origin;
  final Color color;
  final bool correct;

  /// 1 for a single answer, rising with the combo (capped at 3).
  final double strength;

  @override
  State<TouchBurst> createState() => _TouchBurstState();
}

class _TouchBurstState extends State<TouchBurst>
    with SingleTickerProviderStateMixin {
  late final _t = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: widget.correct ? 720 : 520),
  )..forward();

  @override
  void dispose() {
    _t.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: AnimatedBuilder(
      animation: _t,
      builder: (context, _) => _t.isCompleted
          ? const SizedBox.shrink()
          : CustomPaint(
              size: Size.infinite,
              painter: _BurstPainter(
                t: _t.value,
                origin: widget.origin,
                color: widget.color,
                correct: widget.correct,
                strength: widget.strength,
              ),
            ),
    ),
  );
}

class _BurstPainter extends CustomPainter {
  const _BurstPainter({
    required this.t,
    required this.origin,
    required this.color,
    required this.correct,
    required this.strength,
  });

  final double t;
  final Offset origin;
  final Color color;
  final bool correct;
  final double strength;

  static const _gold = Color(0xffffc800);

  @override
  void paint(Canvas canvas, Size size) {
    final ease = Curves.easeOutCubic.transform(t);
    final fade = (1 - t).clamp(0.0, 1.0);
    if (!correct) {
      // Gentle for young players: soft puffs drift up, no cracks.
      final puff = Paint()
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);
      for (var i = 0; i < 6; i++) {
        final a = -math.pi / 2 + (i - 2.5) * .45;
        final p = origin + Offset(math.cos(a), math.sin(a)) * 34 * ease;
        puff.color = const Color(0xff94a3b8).withValues(alpha: .45 * fade);
        canvas.drawCircle(p, 7 + 5 * ease, puff);
      }
      _ring(
        canvas,
        30 * ease,
        const Color(0xfffb923c).withValues(alpha: .5 * fade),
        3 * fade,
      );
      return;
    }
    // Two expanding rings, the second one later and wider.
    _ring(
      canvas,
      30 + 40 * strength * ease,
      color.withValues(alpha: .55 * fade),
      5 * fade,
    );
    if (t > .15) {
      final t2 = ((t - .15) / .85).clamp(0.0, 1.0);
      _ring(
        canvas,
        20 + 70 * strength * Curves.easeOut.transform(t2),
        _gold.withValues(alpha: .45 * (1 - t2)),
        3 * (1 - t2),
      );
    }
    // Sparks thrown out with a little gravity.
    final count = (10 + 6 * strength).round();
    final dot = Paint();
    for (var i = 0; i < count; i++) {
      final a = i / count * math.pi * 2 + (i.isEven ? .2 : -.1);
      final speed = 60 + (i * 37 % 50) * strength;
      final p =
          origin +
          Offset(math.cos(a), math.sin(a)) * speed * ease +
          Offset(0, 40 * t * t);
      dot.color = (i % 3 == 0 ? _gold : color).withValues(alpha: fade);
      final r = (i.isEven ? 3.6 : 2.4) * (1 - t * .6);
      if (i % 4 == 0) {
        _star(canvas, p, r * 1.6, dot);
      } else {
        canvas.drawCircle(p, r, dot);
      }
    }
    // Confetti: bright paper bits tumbling out and falling.
    const confetti = [
      Color(0xffef4444),
      Color(0xfff59e0b),
      Color(0xff22c55e),
      Color(0xff3b82f6),
      Color(0xffa855f7),
      Color(0xffec4899),
    ];
    final bits = (8 + 4 * strength).round();
    for (var i = 0; i < bits; i++) {
      final a = -math.pi / 2 + (i / bits - .5) * 2.6;
      final speed = 70.0 + (i * 29 % 40);
      final p =
          origin +
          Offset(math.cos(a), math.sin(a)) * speed * ease +
          Offset(0, 120 * t * t);
      canvas.save();
      canvas.translate(p.dx, p.dy);
      canvas.rotate(t * 8 + i);
      canvas.drawRect(
        const Rect.fromLTWH(-4, -2, 8, 4),
        Paint()..color = confetti[i % confetti.length].withValues(alpha: fade),
      );
      canvas.restore();
    }
    // "+1" rising from the touch.
    final rise = Curves.easeOutBack.transform((t * 1.4).clamp(0.0, 1.0));
    final text = TextPainter(
      text: TextSpan(
        text: '+1',
        style: TextStyle(
          fontSize: 28 + 5 * strength,
          fontWeight: FontWeight.w900,
          color: color.withValues(alpha: fade),
          shadows: [
            Shadow(
              color: Colors.white.withValues(alpha: fade),
              blurRadius: 0,
              offset: const Offset(0, 2),
            ),
          ],
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    text.paint(
      canvas,
      origin - Offset(text.width / 2, 34 + 34 * rise) + const Offset(14, 0),
    );
  }

  void _ring(Canvas canvas, double radius, Color color, double width) {
    if (width <= 0) return;
    canvas.drawCircle(
      origin,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..color = color,
    );
  }

  void _star(Canvas canvas, Offset c, double r, Paint paint) {
    final path = Path();
    for (var i = 0; i < 8; i++) {
      final a = i * math.pi / 4;
      final rr = i.isEven ? r : r * .4;
      final p = c + Offset(math.cos(a), math.sin(a)) * rr;
      i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
    }
    canvas.drawPath(path..close(), paint);
  }

  @override
  bool shouldRepaint(_BurstPainter old) => old.t != t;
}

/// Small glowing orbs that fly from a global point to a target widget, like
/// match-3 pieces flying to the score. Inserted into the overlay; removes
/// itself when done.
void flyOrbs({
  required BuildContext context,
  required Offset from,
  required GlobalKey target,
  required Color color,
  int count = 5,
  VoidCallback? onArrive,
}) {
  if (Motion.still(context)) {
    onArrive?.call();
    return;
  }
  final overlay = Overlay.maybeOf(context);
  final box = target.currentContext?.findRenderObject() as RenderBox?;
  if (overlay == null || box == null || !box.attached) {
    onArrive?.call();
    return;
  }
  final overlayBox = overlay.context.findRenderObject() as RenderBox?;
  if (overlayBox == null) return;
  final to = overlayBox.globalToLocal(
    box.localToGlobal(box.size.center(Offset.zero)),
  );
  final start = overlayBox.globalToLocal(from);
  late final OverlayEntry entry;
  entry = OverlayEntry(
    builder: (_) => _Orbs(
      from: start,
      to: to,
      color: color,
      count: count,
      onDone: () {
        entry.remove();
        onArrive?.call();
      },
    ),
  );
  overlay.insert(entry);
}

class _Orbs extends StatefulWidget {
  const _Orbs({
    required this.from,
    required this.to,
    required this.color,
    required this.count,
    required this.onDone,
  });

  final Offset from;
  final Offset to;
  final Color color;
  final int count;
  final VoidCallback onDone;

  @override
  State<_Orbs> createState() => _OrbsState();
}

class _OrbsState extends State<_Orbs> with SingleTickerProviderStateMixin {
  late final _t = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 650),
  );

  @override
  void initState() {
    super.initState();
    _t.forward().whenComplete(() {
      if (mounted) widget.onDone();
    });
  }

  @override
  void dispose() {
    _t.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: AnimatedBuilder(
      animation: _t,
      builder: (context, _) => CustomPaint(
        size: Size.infinite,
        painter: _OrbPainter(
          t: _t.value,
          from: widget.from,
          to: widget.to,
          color: widget.color,
          count: widget.count,
        ),
      ),
    ),
  );
}

class _OrbPainter extends CustomPainter {
  const _OrbPainter({
    required this.t,
    required this.from,
    required this.to,
    required this.color,
    required this.count,
  });

  final double t;
  final Offset from;
  final Offset to;
  final Color color;
  final int count;

  @override
  void paint(Canvas canvas, Size size) {
    final glow = Paint()
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5);
    final core = Paint();
    for (var i = 0; i < count; i++) {
      // Each orb leaves a little later and arcs on its own side.
      final local = ((t - i * .06) / (1 - count * .06)).clamp(0.0, 1.0);
      if (local <= 0 || local >= 1) continue;
      final e = Curves.easeInCubic.transform(local);
      final side = (i.isEven ? 1 : -1) * (30 + i * 9.0);
      final mid = Offset.lerp(from, to, .5)! + Offset(side, -60);
      final a = Offset.lerp(from, mid, e)!;
      final b = Offset.lerp(mid, to, e)!;
      final p = Offset.lerp(a, b, e)!;
      // Spinning gold stars rather than plain dots.
      final r = 8.0 * (1 - e * .4);
      glow.color = const Color(0xffffc400).withValues(alpha: .6);
      canvas.drawCircle(p, r * 1.6, glow);
      canvas.save();
      canvas.translate(p.dx, p.dy);
      canvas.rotate(local * 5 + i);
      final star = _star(r);
      core.color = const Color(0xffffc400);
      canvas.drawPath(star, core);
      canvas.drawPath(
        star,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4
          ..color = Colors.white.withValues(alpha: .9),
      );
      canvas.restore();
    }
  }

  static Path _star(double r) {
    final path = Path();
    for (var k = 0; k < 10; k++) {
      final radius = k.isEven ? r : r * .45;
      final a = -math.pi / 2 + k * math.pi / 5;
      final pt = Offset(math.cos(a) * radius, math.sin(a) * radius);
      k == 0 ? path.moveTo(pt.dx, pt.dy) : path.lineTo(pt.dx, pt.dy);
    }
    return path..close();
  }

  @override
  bool shouldRepaint(_OrbPainter old) => old.t != t;
}

/// A short word in big outlined letters that pops in and drifts up, for
/// combo milestones. Plays once.
class MilestoneWord extends StatelessWidget {
  const MilestoneWord({required this.word, required this.color, super.key});

  final String word;
  final Color color;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 1100),
      builder: (context, t, _) {
        final pop = Curves.elasticOut.transform((t * 1.8).clamp(0.0, 1.0));
        final fade = t < .7 ? 1.0 : (1 - (t - .7) / .3);
        return Opacity(
          opacity: fade.clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset(0, -24 * t),
            child: Transform.rotate(
              angle: -.06,
              child: Transform.scale(
                scale: .4 + .6 * pop,
                child: _OutlinedWord(word: word, color: color),
              ),
            ),
          ),
        );
      },
    ),
  );
}

class _OutlinedWord extends StatelessWidget {
  const _OutlinedWord({required this.word, required this.color});

  final String word;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final base = Theme.of(context).textTheme.displaySmall?.copyWith(
      fontWeight: FontWeight.w900,
      letterSpacing: .5,
    );
    return Stack(
      children: [
        Text(
          word,
          style: base?.copyWith(
            foreground: Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 7
              ..strokeJoin = StrokeJoin.round
              ..color = Colors.white,
          ),
        ),
        Text(
          word,
          style: base?.copyWith(
            foreground: Paint()
              ..shader = LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [const Color(0xffffd54a), color],
              ).createShader(const Rect.fromLTWH(0, 0, 0, 44)),
          ),
        ),
      ],
    );
  }
}

/// A combo meter: a pill that grows warmer and bigger with the streak and
/// shatters into falling pieces when the streak breaks.
class ComboMeter extends StatelessWidget {
  const ComboMeter({
    required this.combo,
    required this.broken,
    required this.color,
    super.key,
  });

  final int combo;

  /// The streak just ended at this value (0 when it did not).
  final int broken;
  final Color color;

  @override
  Widget build(BuildContext context) {
    if (broken >= 3) return _Shatter(count: broken, color: color);
    if (combo < 2) return const SizedBox.shrink();
    final heat = ((combo - 2) / 8).clamp(0.0, 1.0);
    final hot = Color.lerp(color, const Color(0xffff5a1f), heat)!;
    return TweenAnimationBuilder<double>(
      key: ValueKey(combo),
      tween: Tween(begin: 1.35, end: 1),
      duration: const Duration(milliseconds: 380),
      curve: Curves.easeOutBack,
      builder: (context, scale, child) =>
          Transform.scale(scale: scale, child: child),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 10 + 4 * heat, vertical: 4),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: LinearGradient(colors: [const Color(0xffffc800), hot]),
          boxShadow: [
            BoxShadow(
              color: hot.withValues(alpha: .35 + .35 * heat),
              blurRadius: 8 + 10 * heat,
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.local_fire_department_rounded,
              size: 16 + 4 * heat,
              color: Colors.white,
            ),
            const SizedBox(width: 3),
            Text(
              '×$combo',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w900,
                fontSize: 14 + 3 * heat,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Shatter extends StatelessWidget {
  const _Shatter({required this.count, required this.color});

  final int count;
  final Color color;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 700),
      builder: (context, t, _) => t >= 1
          ? const SizedBox.shrink()
          : CustomPaint(
              size: const Size(64, 26),
              painter: _ShardPainter(t: t, color: color),
            ),
    ),
  );
}

class _ShardPainter extends CustomPainter {
  const _ShardPainter({required this.t, required this.color});

  final double t;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color.withValues(alpha: 1 - t);
    for (var i = 0; i < 6; i++) {
      final x = size.width * (i + .5) / 6;
      final fall = 70 * t * t * (1 + i % 3 * .3);
      final drift = (i - 2.5) * 14 * t;
      canvas.save();
      canvas.translate(x + drift, size.height / 2 + fall);
      canvas.rotate((i.isEven ? 1 : -1) * t * 3);
      canvas.drawPath(
        Path()
          ..moveTo(-6, -5)
          ..lineTo(6, -3)
          ..lineTo(2, 6)
          ..close(),
        paint,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_ShardPainter old) => old.t != t;
}

/// "3", "2", "1" and then the go word, popping in turn within about a second
/// over the first board. Decoration only: the board is live throughout.
class CountdownCue extends StatelessWidget {
  const CountdownCue({required this.go, required this.color, super.key});

  final String go;
  final Color color;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 1100),
      builder: (context, t, _) {
        if (t >= 1) return const SizedBox.shrink();
        const marks = [.16, .32, .48];
        final index = marks.indexWhere((m) => t < m);
        final start = index <= 0 ? 0.0 : marks[index - 1];
        final end = index < 0 ? 1.0 : marks[index];
        final local =
            ((t - (index < 0 ? .48 : start)) /
                    ((index < 0 ? 1.0 : end) - (index < 0 ? .48 : start)))
                .clamp(0.0, 1.0);
        final word = index < 0 ? go : '${3 - index}';
        final pop = Curves.easeOutBack.transform((local * 2).clamp(0.0, 1.0));
        final fade = index < 0 && local > .6 ? 1 - (local - .6) / .4 : 1.0;
        return Opacity(
          opacity: fade.clamp(0.0, 1.0),
          child: Transform.scale(
            scale: .5 + .7 * pop,
            child: _OutlinedWord(word: word, color: color),
          ),
        );
      },
    ),
  );
}

/// Shards in the skill colour flying out once from the middle, when a
/// session ends and the result card takes the board's place.
class SessionEndBurst extends StatelessWidget {
  const SessionEndBurst({required this.color, super.key});

  final Color color;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 750),
      builder: (context, t, _) => t >= 1
          ? const SizedBox.shrink()
          : CustomPaint(
              size: Size.infinite,
              painter: _EndPainter(t: t, color: color),
            ),
    ),
  );
}

class _EndPainter extends CustomPainter {
  const _EndPainter({required this.t, required this.color});

  final double t;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final centre = Offset(size.width / 2, math.min(size.height / 2, 120));
    final e = Curves.easeOutCubic.transform(t);
    final paint = Paint();
    for (var i = 0; i < 22; i++) {
      final a = i / 22 * math.pi * 2;
      final dist = (90 + (i * 53 % 70)) * e;
      final p =
          centre +
          Offset(math.cos(a), math.sin(a)) * dist +
          Offset(0, 60 * t * t);
      paint.color = (i % 3 == 0 ? const Color(0xffffc800) : color).withValues(
        alpha: 1 - t,
      );
      canvas.save();
      canvas.translate(p.dx, p.dy);
      canvas.rotate(a + t * 4);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(-6, -3, 12, 6),
          const Radius.circular(2),
        ),
        paint,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_EndPainter old) => old.t != t;
}

/// The answer effects of the shared choice screens (touch bursts, cracks,
/// combo meter, milestone words) for custom game screens that grade on
/// their own: it listens to [FeedbackAudio.outcome] while mounted.
class FeelLayer extends StatefulWidget {
  const FeelLayer({required this.child, required this.color, super.key});

  final Widget child;
  final Color color;

  @override
  State<FeelLayer> createState() => _FeelLayerState();
}

class _FeelLayerState extends State<FeelLayer> {
  static final _stack = <_FeelLayerState>[];
  Offset? _tap;
  final _bursts = <Widget>[];
  var _id = 0;
  var _combo = 0;
  var _broken = 0;
  String? _word;

  @override
  void initState() {
    super.initState();
    _stack.add(this);
    FeedbackAudio.onOutcome = _route;
  }

  static void _route(bool correct) {
    if (_stack.isNotEmpty) _stack.last._react(correct);
  }

  @override
  void dispose() {
    _stack.remove(this);
    if (_stack.isEmpty) FeedbackAudio.onOutcome = null;
    super.dispose();
  }

  void _react(bool correct) {
    if (!mounted) return;
    _broken = correct ? 0 : _combo;
    _combo = correct ? _combo + 1 : 0;
    if (!Motion.celebrate(context)) return;
    final box = context.findRenderObject() as RenderBox?;
    final origin = _tap ?? box?.size.center(Offset.zero) ?? Offset.zero;
    final copy = AppLocalizations.of(context);
    setState(() {
      if (_bursts.length > 5) _bursts.removeAt(0);
      _bursts.add(
        Positioned.fill(
          key: ValueKey(_id++),
          child: TouchBurst(
            origin: origin,
            color: widget.color,
            correct: correct,
            strength: math.min(1 + _combo / 4, 3),
          ),
        ),
      );
      _word = correct && _combo >= 5 && _combo % 5 == 0
          ? (_combo >= 15
                ? copy.comboSuper
                : _combo >= 10
                ? copy.comboGreat
                : copy.comboNice)
          : null;
    });
  }

  @override
  Widget build(BuildContext context) => Listener(
    onPointerDown: (event) => _tap = event.localPosition,
    child: Stack(
      clipBehavior: Clip.none,
      children: [
        widget.child,
        ..._bursts,
        if (_word case final word?)
          Positioned(
            top: 40,
            left: 0,
            right: 0,
            child: Center(
              child: MilestoneWord(
                key: ValueKey(_combo),
                word: word,
                color: widget.color,
              ),
            ),
          ),
        if (Motion.celebrate(context) && (_combo >= 2 || _broken >= 3))
          Positioned(
            top: -12,
            right: 4,
            child: IgnorePointer(
              child: ComboMeter(
                combo: _combo,
                broken: _broken,
                color: widget.color,
              ),
            ),
          ),
      ],
    ),
  );
}
