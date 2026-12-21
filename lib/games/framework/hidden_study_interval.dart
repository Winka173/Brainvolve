import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/design/motion.dart';
import '../../core/design/skill_palette.dart';
import 'choice_training_screen.dart';

/// Keeps a study board concealed while its recall interval elapses.
class HiddenStudyInterval extends StatefulWidget {
  const HiddenStudyInterval({
    super.key,
    required this.duration,
    required this.heading,
    required this.waiting,
    required this.ready,
    required this.revealLabel,
    required this.reveal,
  });

  final Duration duration;
  final String heading;
  final String waiting;
  final String ready;
  final String revealLabel;
  final VoidCallback? reveal;

  @override
  State<HiddenStudyInterval> createState() => _HiddenStudyIntervalState();
}

class _HiddenStudyIntervalState extends State<HiddenStudyInterval> {
  late final Timer _timer;
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer(widget.duration, () => setState(() => _ready = true));
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const SizedBox(height: 16),
      Center(child: _MemoryOrb(ready: _ready)),
      const SizedBox(height: 12),
      Center(child: ChoiceHeading(widget.heading)),
      const SizedBox(height: 8),
      Semantics(
        liveRegion: true,
        child: Text(
          _ready ? widget.ready : widget.waiting,
          textAlign: TextAlign.center,
        ),
      ),
      const SizedBox(height: 20),
      FilledButton(
        onPressed: _ready ? widget.reveal : null,
        child: Text(widget.revealLabel),
      ),
    ],
  );
}

/// The hidden board as a soft orb in the skill colour: a dashed ring while
/// the memory settles, a lit ring that pops once when it is time to recall.
/// No motion while waiting, so the recall interval is never disturbed.
class _MemoryOrb extends StatelessWidget {
  const _MemoryOrb({required this.ready});

  final bool ready;

  @override
  Widget build(BuildContext context) {
    final glow =
        GameSkillScope.maybeOf(
          context,
        )?.colors(Theme.of(context).brightness).glow ??
        Theme.of(context).colorScheme.primary;
    final orb = Container(
      width: 96,
      height: 96,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [
            glow.withValues(alpha: ready ? .38 : .2),
            glow.withValues(alpha: .06),
          ],
        ),
        boxShadow: ready
            ? [BoxShadow(color: glow.withValues(alpha: .45), blurRadius: 22)]
            : null,
      ),
      child: CustomPaint(
        painter: _OrbRing(color: glow, ready: ready),
        child: Icon(
          ready ? Icons.visibility_rounded : Icons.visibility_off_outlined,
          size: 42,
          color: glow,
        ),
      ),
    );
    if (!ready || Motion.still(context)) return ExcludeSemantics(child: orb);
    return ExcludeSemantics(
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: .8, end: 1),
        duration: const Duration(milliseconds: 420),
        curve: Curves.elasticOut,
        builder: (context, scale, child) =>
            Transform.scale(scale: scale, child: child),
        child: orb,
      ),
    );
  }
}

class _OrbRing extends CustomPainter {
  const _OrbRing({required this.color, required this.ready});

  final Color color;
  final bool ready;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(3);
    final paint = Paint()
      ..color = color.withValues(alpha: ready ? .9 : .45)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    if (ready) {
      canvas.drawOval(rect, paint);
      return;
    }
    const dashes = 16;
    for (var i = 0; i < dashes; i++) {
      final start = i * 2 * 3.14159265 / dashes;
      canvas.drawArc(rect, start, 3.14159265 / dashes, false, paint);
    }
  }

  @override
  bool shouldRepaint(_OrbRing old) => old.ready != ready || old.color != color;
}
