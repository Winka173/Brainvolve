import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/audio/haptics.dart';
import '../../core/design/skill_palette.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../core/design/finite_motion.dart';
import '../../core/design/motion.dart';

/// Shared "game feel" around a board. When an answer is graded it bounces
/// and sparks in the skill colour (right) or shakes briefly (wrong), each
/// with a matching haptic. A new round slides in. Consecutive right answers
/// show a small ×N badge, which is decoration only and never scored. With
/// reduced motion the board only changes state, without movement.
class AnswerFeedback extends StatefulWidget {
  const AnswerFeedback({
    super.key,
    required this.round,
    required this.reviewing,
    required this.correct,
    required this.child,
  });

  final int round;
  final bool reviewing;
  final bool correct;
  final Widget child;

  @override
  State<AnswerFeedback> createState() => _AnswerFeedbackState();
}

class _AnswerFeedbackState extends State<AnswerFeedback>
    with TickerProviderStateMixin {
  late final _hit = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 520),
  );
  var _wasCorrect = false;
  var _combo = 0;

  @override
  void didUpdateWidget(AnswerFeedback old) {
    super.didUpdateWidget(old);
    if (widget.reviewing && !old.reviewing) {
      _wasCorrect = widget.correct;
      _combo = widget.correct ? _combo + 1 : 0;
      widget.correct ? Haptics.success() : Haptics.miss();
      if (!Motion.still(context)) _hit.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _hit.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final celebrate = Motion.celebrate(context);
    final skill = GameSkillScope.maybeOf(
      context,
    )?.colors(Theme.of(context).brightness);
    final glow = skill?.glow ?? Theme.of(context).colorScheme.primary;
    final board = AnimatedBuilder(
      animation: _hit,
      builder: (context, child) {
        // Always the same Transform, so the board keeps its own state.
        final t = _hit.value;
        final moving = t > 0 && t < 1;
        // Quick rise then settle reads as success; a decaying shake as a miss.
        final scale = moving && _wasCorrect
            ? 1 + .035 * math.sin(math.pi * t) * (1 - t * .4)
            : 1.0;
        final dx = moving && !_wasCorrect
            ? 9 * math.sin(t * math.pi * 6) * (1 - t)
            : 0.0;
        return Transform(
          alignment: Alignment.center,
          transform: Matrix4.translationValues(dx, 0, 0)
            ..scaleByDouble(scale, scale, 1, 1),
          child: child,
        );
      },
      child: widget.child,
    );
    return Stack(
      clipBehavior: Clip.none,
      children: [
        AnimatedSwitcher(
          duration: Motion.of(context, MotionToken.fastSpatial),
          switchInCurve: Motion.curve(context, MotionToken.fastSpatial),
          switchOutCurve: Curves.easeIn,
          layoutBuilder: (current, previous) => Stack(
            alignment: Alignment.topCenter,
            children: [...previous, ?current],
          ),
          transitionBuilder: (child, animation) => FadeTransition(
            opacity: animation,
            child: SlideTransition(
              position: Tween(
                begin: const Offset(.08, 0),
                end: Offset.zero,
              ).animate(animation),
              child: child,
            ),
          ),
          child: KeyedSubtree(key: ValueKey(widget.round), child: board),
        ),
        if (celebrate)
          Positioned.fill(
            child: IgnorePointer(
              child: AnimatedBuilder(
                animation: _hit,
                builder: (context, _) => _wasCorrect && _hit.isAnimating
                    ? CustomPaint(painter: _Sparks(_hit.value, glow))
                    : const SizedBox.shrink(),
              ),
            ),
          ),
        // A right answer outlines the board in the skill colour at once.
        if (widget.reviewing && _wasCorrect)
          Positioned.fill(
            child: IgnorePointer(
              child: TweenAnimationBuilder<double>(
                key: ValueKey(widget.round),
                tween: Tween(begin: 1, end: 0),
                duration: Motion.of(context, MotionToken.slowEffects) * 2,
                builder: (context, t, _) => DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: glow.withValues(alpha: t),
                      width: 3,
                    ),
                  ),
                ),
              ),
            ),
          ),
        // Every fifth right answer in a row gets a short cheer.
        if (celebrate && widget.reviewing && _combo >= 5 && _combo % 5 == 0)
          Positioned(
            top: -14,
            left: 0,
            right: 0,
            child: IgnorePointer(
              child: Center(
                child: CelebrationBurst(
                  child: _ComboBadge(count: _combo, color: glow, cheer: true),
                ),
              ),
            ),
          ),
        if (_combo >= 3 && widget.reviewing && _combo % 5 != 0)
          Positioned(
            top: -6,
            right: 0,
            child: _ComboBadge(count: _combo, color: glow),
          ),
      ],
    );
  }
}

class _ComboBadge extends StatelessWidget {
  const _ComboBadge({
    required this.count,
    required this.color,
    this.cheer = false,
  });

  final int count;
  final Color color;
  final bool cheer;

  @override
  Widget build(BuildContext context) => Semantics(
    label: AppLocalizations.of(context).comboLabel(count),
    child: TweenAnimationBuilder<double>(
      tween: Tween(begin: .6, end: 1),
      duration: Motion.of(context, MotionToken.fastSpatial),
      curve: Motion.curve(context, MotionToken.fastSpatial),
      builder: (context, scale, child) =>
          Transform.scale(scale: scale, child: child),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(99),
        ),
        child: Text(
          cheer ? AppLocalizations.of(context).comboCheer(count) : '×$count',
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    ),
  );
}

class _Sparks extends CustomPainter {
  _Sparks(this.t, this.color);

  final double t;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final random = math.Random(3);
    final centre = Offset(size.width / 2, size.height * .45);
    final eased = Curves.easeOutCubic.transform(t);
    final paint = Paint();
    for (var i = 0; i < 14; i++) {
      final angle = random.nextDouble() * math.pi * 2;
      final reach =
          (size.shortestSide * .25 + random.nextDouble() * 60) * eased;
      paint.color = (i.isEven ? color : const Color(0xffffc800)).withValues(
        alpha: (1 - t) * .85,
      );
      canvas.drawCircle(
        centre + Offset(math.cos(angle), math.sin(angle)) * reach,
        2.5 + random.nextDouble() * 3,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_Sparks old) => old.t != t || old.color != color;
}

/// Marks answer options once a round is graded: the right option gets a
/// green outline and tick, a wrong pick a red outline and cross, so the
/// player sees the right answer straight away. Both are also announced.
class ChoiceMark extends StatelessWidget {
  const ChoiceMark({
    super.key,
    required this.reviewing,
    required this.answer,
    required this.chosen,
    required this.child,
  });

  final bool reviewing;
  final bool answer;
  final bool chosen;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (!reviewing || (!answer && !chosen)) return child;
    final copy = AppLocalizations.of(context);
    final color = answer
        ? const Color(0xff15803d)
        : Theme.of(context).colorScheme.error;
    return Semantics(
      value: answer ? copy.choiceMarkRight : copy.choiceMarkYours,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          DecoratedBox(
            position: DecorationPosition.foreground,
            decoration: BoxDecoration(
              border: Border.all(color: color, width: 3),
              borderRadius: BorderRadius.circular(14),
            ),
            child: child,
          ),
          Positioned(
            top: -8,
            right: -8,
            child: ExcludeSemantics(
              child: CircleAvatar(
                radius: 11,
                backgroundColor: color,
                child: Icon(
                  answer ? Icons.check_rounded : Icons.close_rounded,
                  size: 15,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
