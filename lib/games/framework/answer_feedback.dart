import 'dart:async';
import 'candy_mark.dart';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/audio/haptics.dart';
import '../../core/design/skill_palette.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../core/design/finite_motion.dart';
import '../../core/design/motion.dart';
import 'play_effects.dart';
import 'board_kit.dart';
import 'round_review_action.dart';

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
    this.flyTarget,
    this.onOrbsArrived,
    this.fast = false,
    this.onIdle,
  });

  /// The answer came much quicker than this player's usual pace.
  final bool fast;

  /// Called when the idle nudge fires (no touch for eight seconds).
  final VoidCallback? onIdle;

  final int round;
  final bool reviewing;
  final bool correct;
  final Widget child;

  /// Where right-answer orbs fly to (a score counter), if any.
  final GlobalKey? flyTarget;
  final VoidCallback? onOrbsArrived;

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
  var _broken = 0;
  Offset? _tapLocal;
  Offset? _tapGlobal;
  final _bursts = <Widget>[];
  var _burstId = 0;
  String? _milestone;
  Timer? _idle;
  var _idleTick = 0;

  /// After eight seconds without a touch the board breathes once, as a
  /// gentle nudge. It is a one-off timer, so it never runs on its own clock
  /// and it is cancelled by any touch, a graded answer or leaving.
  void _armIdle() {
    _idle?.cancel();
    if (widget.reviewing) return;
    _idle = Timer(const Duration(seconds: 8), () {
      if (mounted && !widget.reviewing && Motion.celebrate(context)) {
        setState(() => _idleTick++);
        widget.onIdle?.call();
      }
    });
  }

  @override
  void initState() {
    super.initState();
    _armIdle();
  }

  @override
  void didUpdateWidget(AnswerFeedback old) {
    super.didUpdateWidget(old);
    if (widget.reviewing != old.reviewing || widget.round != old.round) {
      _armIdle();
    }
    if (widget.round != old.round) {
      _bursts.clear();
      _milestone = null;
      _broken = 0;
      _tapLocal = null;
      _tapGlobal = null;
    }
    if (widget.reviewing && !old.reviewing) {
      _wasCorrect = widget.correct;
      _broken = widget.correct ? 0 : _combo;
      _combo = widget.correct ? _combo + 1 : 0;
      widget.correct ? Haptics.success() : Haptics.miss();
      // A quick right answer gets a second, lighter tick.
      if (widget.correct && widget.fast) {
        Future<void>.delayed(
          const Duration(milliseconds: 90),
          Haptics.selection,
        );
      }
      if (!Motion.still(context)) {
        // Hit-stop: a big milestone holds the pop for a beat first.
        final hold = widget.correct && _combo >= 10 && _combo % 10 == 0;
        if (hold) {
          _hit.value = .25;
          Future<void>.delayed(const Duration(milliseconds: 80), () {
            if (mounted) _hit.forward(from: .25);
          });
        } else {
          _hit.forward(from: 0);
        }
      }
      _celebrateAnswer();
    }
  }

  void _celebrateAnswer() {
    if (!Motion.celebrate(context)) {
      if (widget.correct) widget.onOrbsArrived?.call();
      return;
    }
    final glow =
        GameSkillScope.maybeOf(
          context,
        )?.colors(Theme.of(context).brightness).glow ??
        Theme.of(context).colorScheme.primary;
    final box = context.findRenderObject() as RenderBox?;
    final origin =
        _tapLocal ?? (box == null ? Offset.zero : box.size.center(Offset.zero));
    if (widget.correct && widget.fast) {
      _bursts.add(
        Positioned(
          key: ValueKey(_burstId++),
          left: origin.dx - 60,
          top: origin.dy - 70,
          width: 120,
          child: Center(
            child: _FastLabel(text: AppLocalizations.of(context).fastCue),
          ),
        ),
      );
    }
    _bursts.add(
      Positioned.fill(
        key: ValueKey(_burstId++),
        child: TouchBurst(
          origin: origin,
          color: glow,
          correct: widget.correct,
          strength: math.min(1 + _combo / 4, 3),
        ),
      ),
    );
    if (widget.correct && _combo >= 5 && _combo % 5 == 0) {
      final copy = AppLocalizations.of(context);
      _milestone = _combo >= 15
          ? copy.comboSuper
          : _combo >= 10
          ? copy.comboGreat
          : copy.comboNice;
    }
    if (widget.correct) {
      final target = widget.flyTarget;
      final from =
          _tapGlobal ??
          box?.localToGlobal(box.size.center(Offset.zero)) ??
          Offset.zero;
      if (target == null) {
        widget.onOrbsArrived?.call();
      } else {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          flyOrbs(
            context: context,
            from: from,
            target: target,
            color: glow,
            count: math.min(3 + _combo, 8),
            onArrive: widget.onOrbsArrived,
          );
        });
      }
    }
  }

  @override
  void dispose() {
    _idle?.cancel();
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
            ? 5 * math.sin(t * math.pi * 4) * (1 - t)
            : moving && _wasCorrect && _combo >= 10 && _combo % 10 == 0
            ? 5 * math.sin(t * math.pi * 8) * (1 - t)
            : 0.0;
        return Transform(
          alignment: Alignment.center,
          transform: Matrix4.translationValues(dx, 0, 0)
            ..scaleByDouble(scale, scale, 1, 1),
          child: child,
        );
      },
      child: Listener(
        onPointerDown: (event) {
          _armIdle();
          _tapLocal = event.localPosition;
          _tapGlobal = event.position;
        },
        child: TweenAnimationBuilder<double>(
          key: ValueKey(_idleTick),
          tween: Tween(begin: _idleTick == 0 ? 1 : 0, end: 1),
          duration: const Duration(milliseconds: 1400),
          builder: (context, t, child) => Transform.scale(
            scale: 1 + .015 * math.sin(t * math.pi),
            child: child,
          ),
          child: widget.child,
        ),
      ),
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
          // The next board drops in from above and settles; the old one
          // fades out where it was.
          transitionBuilder: (child, animation) => FadeTransition(
            opacity: animation,
            child: SlideTransition(
              position: Tween(
                begin: const Offset(0, -.06),
                end: Offset.zero,
              ).animate(animation),
              child: ScaleTransition(
                scale: Tween(begin: .94, end: 1.0).animate(animation),
                child: child,
              ),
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
        // A wrong answer flashes the board edge red once.
        if (widget.reviewing && !_wasCorrect)
          Positioned.fill(
            child: IgnorePointer(
              child: TweenAnimationBuilder<double>(
                key: ValueKey(widget.round),
                tween: Tween(begin: 1, end: 0),
                duration: Motion.of(context, MotionToken.slowEffects) * 2,
                builder: (context, t, _) => DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    color: const Color(0xffef4444).withValues(alpha: .07 * t),
                    border: Border.all(
                      color: const Color(0xffef4444).withValues(alpha: t),
                      width: 3,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ..._bursts,
        if (_milestone case final word? when celebrate && widget.reviewing)
          Positioned(
            top: 40,
            left: 0,
            right: 0,
            child: Center(
              child: MilestoneWord(
                key: ValueKey(_combo),
                word: word,
                color: glow,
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
        if (celebrate && (_combo >= 2 || _broken >= 3))
          Positioned(
            top: -12,
            right: 4,
            child: IgnorePointer(
              child: ComboMeter(
                combo: _combo,
                broken: widget.reviewing ? _broken : 0,
                color: glow,
              ),
            ),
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

/// Global centre of the right option's mark this round, so a wrong pick can
/// point to it.
final _answerCentre = ValueNotifier<Offset?>(null);

/// Marks answer options once a round is graded: the right option gets a
/// green outline and tick and pops up for a moment; a wrong pick gets a red
/// outline and cross, and an arrow travels from it to the right option.
/// Both are also announced.
class ChoiceMark extends StatefulWidget {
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
  State<ChoiceMark> createState() => _ChoiceMarkState();
}

class _ChoiceMarkState extends State<ChoiceMark> {
  @override
  void didUpdateWidget(ChoiceMark old) {
    super.didUpdateWidget(old);
    if (!widget.reviewing && old.reviewing) _answerCentre.value = null;
  }

  void _publish() {
    if (!widget.reviewing || !widget.answer || !mounted) return;
    final box = context.findRenderObject() as RenderBox?;
    if (box == null || !box.attached || !box.hasSize) return;
    _answerCentre.value = box.localToGlobal(box.size.center(Offset.zero));
  }

  @override
  Widget build(BuildContext context) {
    final answer = widget.answer, chosen = widget.chosen;
    if (!widget.reviewing || (!answer && !chosen)) return widget.child;
    if (answer) WidgetsBinding.instance.addPostFrameCallback((_) => _publish());
    final copy = AppLocalizations.of(context);
    // The same right/wrong colours as the feedback sheet, in every game.
    final color = answer
        ? RoundReviewAction.rightDeep
        : RoundReviewAction.wrongDeep;
    final still = Motion.still(context);
    final candy = BoardSkin.of(context)?.candy ?? false;
    // Passthrough keeps the option's own width (full-width rows stay full).
    Widget marked = Stack(
      clipBehavior: Clip.none,
      fit: StackFit.passthrough,
      children: [
        DecoratedBox(
          position: DecorationPosition.foreground,
          decoration: BoxDecoration(
            border: Border.all(color: color, width: 3),
            borderRadius: BorderRadius.circular(14),
          ),
          child: widget.child,
        ),
        Positioned(
          top: -8,
          right: -8,
          child: ExcludeSemantics(
            child: CircleAvatar(
              radius: 11,
              backgroundColor: color,
              child: Icon(
                answer ? CandyIcons.check : CandyIcons.cross,
                size: 15,
                color: Colors.white,
              ),
            ),
          ),
        ),
      ],
    );
    if (answer && candy) {
      marked = Stack(
        clipBehavior: Clip.none,
        fit: StackFit.passthrough,
        children: [
          marked,
          Positioned(
            top: -12,
            left: -10,
            child: IgnorePointer(child: _StarStamp(still: still)),
          ),
        ],
      );
    }
    if (answer && !still) {
      // The right option hops up above the others, then lands.
      marked = TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: const Duration(milliseconds: 420),
        builder: (context, t, child) {
          final hop = math.sin(t * math.pi);
          // Two green flashes around the right option.
          final flash = math.pow(math.sin(t * math.pi * 2), 2).toDouble();
          return Transform.translate(
            offset: Offset(0, -8 * hop),
            child: Transform.scale(
              scale: 1 + .06 * hop,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [
                    BoxShadow(
                      color: RoundReviewAction.right.withValues(
                        alpha: .55 * flash,
                      ),
                      blurRadius: 16 * flash,
                      spreadRadius: 2 * flash,
                    ),
                  ],
                ),
                child: child,
              ),
            ),
          );
        },
        child: marked,
      );
    }
    if (chosen && !answer && !still) {
      // The wrong pick shakes once before the arrow points the way.
      marked = TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: const Duration(milliseconds: 380),
        builder: (context, t, child) {
          final w = math.sin(t * math.pi * 5) * (1 - t);
          // Candy Pop boards wobble like jelly instead of sliding.
          return candy
              ? Transform(
                  alignment: Alignment.bottomCenter,
                  transform: Matrix4.diagonal3Values(
                    1 + .07 * w,
                    1 - .07 * w,
                    1,
                  ),
                  child: child,
                )
              : Transform.translate(offset: Offset(6 * w, 0), child: child);
        },
        child: marked,
      );
      marked = ValueListenableBuilder<Offset?>(
        valueListenable: _answerCentre,
        builder: (context, target, child) => target == null
            ? child!
            : TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: 1),
                duration: const Duration(milliseconds: 520),
                curve: Curves.easeOutCubic,
                builder: (context, t, child) => CustomPaint(
                  foregroundPainter: _PointerArrow(
                    context: context,
                    target: target,
                    t: t,
                    color: RoundReviewAction.rightDeep,
                  ),
                  child: child,
                ),
                child: child,
              ),
        child: marked,
      );
    }
    return Semantics(
      value: answer ? copy.choiceMarkRight : copy.choiceMarkYours,
      child: marked,
    );
  }
}

/// A curved arrow from the wrong pick toward the right option, drawn
/// outside the pick's own bounds.
class _PointerArrow extends CustomPainter {
  _PointerArrow({
    required this.context,
    required this.target,
    required this.t,
    required this.color,
  });

  final BuildContext context;
  final Offset target;
  final double t;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final box = context.findRenderObject() as RenderBox?;
    if (box == null || !box.attached) return;
    final start = size.center(Offset.zero);
    final end = box.globalToLocal(target);
    if ((end - start).distance < 24) return;
    final mid = Offset.lerp(start, end, .5)! + Offset(0, -36);
    final path = Path()
      ..moveTo(start.dx, start.dy)
      ..quadraticBezierTo(mid.dx, mid.dy, end.dx, end.dy);
    final metric = path.computeMetrics().first;
    final drawn = metric.extractPath(0, metric.length * t);
    final paint = Paint()
      ..color = color.withValues(alpha: .85)
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(drawn, paint);
    final tip = metric.getTangentForOffset(metric.length * t);
    if (tip != null && t > .2) {
      final dir = tip.vector;
      final left = Offset(-dir.dy, dir.dx);
      final head = Path()
        ..moveTo(tip.position.dx, tip.position.dy)
        ..lineTo(
          tip.position.dx - dir.dx * 10 + left.dx * 6,
          tip.position.dy - dir.dy * 10 + left.dy * 6,
        )
        ..lineTo(
          tip.position.dx - dir.dx * 10 - left.dx * 6,
          tip.position.dy - dir.dy * 10 - left.dy * 6,
        )
        ..close();
      canvas.drawPath(head, Paint()..color = color);
    }
  }

  @override
  bool shouldRepaint(_PointerArrow old) => old.t != t || old.target != target;
}

/// "Fast!" rising from a quick right answer, once.
class _FastLabel extends StatelessWidget {
  const _FastLabel({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 650),
      builder: (context, t, _) => Opacity(
        opacity: (t < .7 ? 1.0 : 1 - (t - .7) / .3).clamp(0.0, 1.0),
        child: Transform.translate(
          offset: Offset(0, -26 * t),
          child: Transform.scale(
            scale:
                .6 +
                .4 * Curves.elasticOut.transform((t * 1.6).clamp(0.0, 1.0)),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                gradient: const LinearGradient(
                  colors: [Color(0xff22d3ee), Color(0xff6366f1)],
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.bolt_rounded, size: 16, color: Colors.white),
                  Text(
                    text,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// A gold star sticker that slams onto the right answer on Candy Pop
/// boards: drops in large, lands tilted, settles once.
class _StarStamp extends StatelessWidget {
  const _StarStamp({required this.still});

  final bool still;

  @override
  Widget build(BuildContext context) {
    final star = Container(
      width: 34,
      height: 34,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const RadialGradient(
          center: Alignment(-.3, -.4),
          colors: [Color(0xffffe680), Color(0xffffb300)],
        ),
        border: Border.all(color: Colors.white, width: 2.5),
        boxShadow: const [
          BoxShadow(
            color: Color(0x66000000),
            blurRadius: 4,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: const Icon(Icons.star_rounded, color: Colors.white, size: 22),
    );
    if (still) return Transform.rotate(angle: -.26, child: star);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 380),
      curve: Curves.easeOutBack,
      builder: (context, t, child) => Opacity(
        opacity: t.clamp(0.0, 1.0),
        child: Transform.rotate(
          angle: -.26 - .6 * (1 - t),
          child: Transform.scale(scale: 2.2 - 1.2 * t, child: child),
        ),
      ),
      child: star,
    );
  }
}
