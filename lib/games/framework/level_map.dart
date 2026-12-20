import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/design/motion.dart';
import '../../core/design/skill_palette.dart';
import '../../l10n/generated/app_localizations.dart';
import 'puzzle_levels.dart';

/// A winding, horizontally scrolling trail of numbered levels, like a
/// match-3 saga map: finished levels are gold, the open one glows in the
/// skill colour, later ones are locked. Every tenth level is a bigger
/// milestone stop. Only a window around the open level is built.
class LevelMap extends StatefulWidget {
  const LevelMap({
    required this.selected,
    required this.open,
    required this.done,
    required this.onSelect,
    this.locked = false,
    this.stars = const {},
    super.key,
  });

  /// Best stars per finished level (0-3).
  final Map<int, int> stars;

  final int selected;
  final int open;
  final Set<int> done;
  final ValueChanged<int> onSelect;
  final bool locked;

  static const _step = 64.0;
  static const height = 132.0;

  @override
  State<LevelMap> createState() => _LevelMapState();
}

class _LevelMapState extends State<LevelMap> {
  late final ScrollController _scroll;

  int get _first => math.max(1, widget.open - 15);
  int get _last => math.min(puzzleLevelCount, widget.open + 10);

  double _offsetFor(int level) => (level - _first) * LevelMap._step;

  @override
  void initState() {
    super.initState();
    _scroll = ScrollController(
      initialScrollOffset: math.max(0, _offsetFor(widget.selected) - 120),
    );
  }

  @override
  void didUpdateWidget(LevelMap old) {
    super.didUpdateWidget(old);
    if (old.selected != widget.selected && _scroll.hasClients) {
      final target = math
          .max(0.0, _offsetFor(widget.selected) - 120)
          .clamp(0.0, _scroll.position.maxScrollExtent);
      Motion.still(context)
          ? _scroll.jumpTo(target)
          : _scroll.animateTo(
              target,
              duration: const Duration(milliseconds: 380),
              curve: Curves.easeOutCubic,
            );
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  static double _y(int level) =>
      LevelMap.height / 2 + 30 * math.sin(level * .9);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final skill = GameSkillScope.maybeOf(context)?.colors(theme.brightness);
    final glow = skill?.glow ?? theme.colorScheme.primary;
    final copy = AppLocalizations.of(context);
    final count = _last - _first + 1;
    final width = count * LevelMap._step + 40;
    return SizedBox(
      height: LevelMap.height,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [glow.withValues(alpha: .10), glow.withValues(alpha: .22)],
          ),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: SingleChildScrollView(
            controller: _scroll,
            scrollDirection: Axis.horizontal,
            child: SizedBox(
              width: width,
              height: LevelMap.height,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: CustomPaint(
                      painter: _TrailPainter(
                        first: _first,
                        last: _last,
                        open: widget.open,
                        color: glow,
                        y: _y,
                      ),
                    ),
                  ),
                  for (var level = _first; level <= _last; level++)
                    Positioned(
                      left: 20 + (level - _first) * LevelMap._step - 22,
                      top: _y(level) - 22,
                      child: _Stop(
                        level: level,
                        label: copy.puzzleLevel(level),
                        done: widget.done.contains(level),
                        stars: widget.stars[level] ?? 0,
                        open: level <= widget.open,
                        selected: level == widget.selected,
                        milestone: level % 10 == 0,
                        color: glow,
                        onTap: widget.locked || level > widget.open
                            ? null
                            : () => widget.onSelect(level),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TrailPainter extends CustomPainter {
  const _TrailPainter({
    required this.first,
    required this.last,
    required this.open,
    required this.color,
    required this.y,
  });

  final int first;
  final int last;
  final int open;
  final Color color;
  final double Function(int) y;

  @override
  void paint(Canvas canvas, Size size) {
    Offset at(int level) =>
        Offset(20 + (level - first) * LevelMap._step, y(level));
    final walked = Path();
    final ahead = Path();
    for (var level = first; level < last; level++) {
      final a = at(level), b = at(level + 1);
      final mid = Offset((a.dx + b.dx) / 2, (a.dy + b.dy) / 2);
      final path = level < open ? walked : ahead;
      path
        ..moveTo(a.dx, a.dy)
        ..quadraticBezierTo(mid.dx, a.dy, mid.dx, mid.dy)
        ..quadraticBezierTo(mid.dx, b.dy, b.dx, b.dy);
    }
    canvas.drawPath(
      walked,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 9
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xffffc800).withValues(alpha: .55),
    );
    final dash = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round
      ..color = color.withValues(alpha: .35);
    for (final metric in ahead.computeMetrics()) {
      for (var d = 0.0; d < metric.length; d += 14) {
        canvas.drawPath(metric.extractPath(d, d + 6), dash);
      }
    }
  }

  @override
  bool shouldRepaint(_TrailPainter old) =>
      old.first != first || old.last != last || old.open != open;
}

class _Stop extends StatelessWidget {
  const _Stop({
    required this.level,
    required this.label,
    required this.done,
    required this.open,
    required this.selected,
    required this.milestone,
    required this.color,
    required this.onTap,
    this.stars = 0,
  });

  final int stars;

  final int level;
  final String label;
  final bool done;
  final bool open;
  final bool selected;
  final bool milestone;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final size = milestone ? 44.0 : 38.0;
    final face = done
        ? const [Color(0xffffe066), Color(0xfff5a300)]
        : open
        ? [Color.lerp(color, Colors.white, .35)!, color]
        : const [Color(0xffe5e7eb), Color(0xffb6bcc6)];
    final ink = done
        ? const Color(0xff5c3a00)
        : open
        ? Colors.white
        : const Color(0xff6b7280);
    Widget stop = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: face,
        ),
        border: Border.all(
          color: selected ? Colors.white : Colors.white.withValues(alpha: .7),
          width: selected ? 3.5 : 2,
        ),
        boxShadow: [
          BoxShadow(
            color: (done ? const Color(0xfff5a300) : color).withValues(
              alpha: selected ? .6 : .25,
            ),
            blurRadius: selected ? 14 : 6,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      alignment: Alignment.center,
      child: !open
          ? Icon(Icons.lock_rounded, size: 16, color: ink)
          : milestone && !done
          ? Icon(Icons.flag_rounded, size: 20, color: ink)
          : Text(
              '$level',
              style: TextStyle(
                color: ink,
                fontWeight: FontWeight.w900,
                fontSize: level >= 100 ? 12 : 15,
              ),
            ),
    );
    if (selected && !Motion.still(context)) {
      stop = TweenAnimationBuilder<double>(
        key: ValueKey(level),
        tween: Tween(begin: 0, end: 1),
        duration: const Duration(milliseconds: 600),
        curve: Curves.elasticOut,
        builder: (context, t, child) =>
            Transform.scale(scale: .8 + .2 * t, child: child),
        child: stop,
      );
    }
    return Semantics(
      button: onTap != null,
      selected: selected,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: GestureDetector(
        onTap: onTap,
        child: SizedBox(
          width: 44,
          height: 44,
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              stop,
              if (done && stars > 0)
                Positioned(
                  bottom: -9,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (var i = 0; i < 3; i++)
                        Icon(
                          Icons.star_rounded,
                          size: 11,
                          color: i < stars
                              ? const Color(0xffffb800)
                              : const Color(0x55000000),
                        ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
