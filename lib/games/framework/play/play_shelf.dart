import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'play_motion.dart';
import 'play_tone.dart';

/// When a streak's blocks lock into one bar, counted from the answer.
const double streakLockMs = 800;

/// The rounds so far: every finished round throws a block down here and Dot
/// walks along the row it builds. Three or more right in a row lock into one
/// bar. Right blocks are tall with a tick, wrong ones low with a cross.
class PlayShelf extends StatelessWidget {
  const PlayShelf({
    super.key,
    required this.marks,
    required this.total,
    required this.sinceVerdict,
    required this.sinceEnter,
    required this.verdict,
    required this.clock,
    this.from,
  });

  final List<bool> marks;
  final int total;

  /// Whether the last of [marks] is being shown right now.
  final bool? verdict;

  /// Milliseconds since the verdict and since this board entered.
  final double Function() sinceVerdict, sinceEnter;
  final Listenable clock;

  /// Where the new block starts, in this widget's coordinates.
  final Offset? Function()? from;

  static const double height = 84;

  /// More rounds than this do not fit as blocks; the HUD counts them.
  static const most = 12;

  static int streakOf(List<bool> marks) {
    var n = 0;
    while (n < marks.length && marks[marks.length - 1 - n]) {
      n++;
    }
    return n;
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(
      size: const Size(double.infinity, height),
      painter: _ShelfPainter(
        this,
        PlayTheme.of(context),
        playText(context, 30, display: true, color: PlayTone.onFace, height: 1),
        Directionality.of(context) == TextDirection.rtl,
      ),
    ),
  );
}

/// A small thick block, for places where a widget each would be too much.
void paintSlab(
  Canvas canvas,
  Rect rect,
  Color face,
  double depth,
  double radius, [
  Color? outline,
]) {
  final r = Radius.circular(radius);
  final top = RRect.fromLTRBR(
    rect.left,
    rect.top,
    rect.right,
    rect.bottom - depth,
    r,
  );
  final side = RRect.fromRectAndRadius(rect, r);
  final line = outline == null
      ? null
      : (Paint()
          ..color = outline
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2);
  canvas.drawRRect(side, Paint()..color = PlayTone.edge(face));
  if (line != null) canvas.drawRRect(side.deflate(1), line);
  canvas.drawRRect(top, Paint()..color = face);
  if (line != null) canvas.drawRRect(top.deflate(1), line);
}

/// A finished tick or cross centred on [c].
void paintMark(Canvas canvas, Offset c, double size, bool right, Color color) {
  final pen = Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeWidth = size * .2
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;
  Offset at(double x, double y) => c + Offset(x - .5, y - .5) * size;
  if (right) {
    canvas.drawPath(
      Path()..addPolygon([at(.16, .54), at(.41, .77), at(.85, .25)], false),
      pen,
    );
  } else {
    canvas
      ..drawLine(at(.22, .22), at(.78, .78), pen)
      ..drawLine(at(.78, .22), at(.22, .78), pen);
  }
}

class _ShelfPainter extends CustomPainter {
  _ShelfPainter(this.w, this.tone, this.figure, this.rtl)
    : super(repaint: w.clock);

  final PlayShelf w;
  final PlayTone tone;
  final TextStyle figure;
  final bool rtl;

  @override
  void paint(Canvas canvas, Size size) {
    final marks = w.marks, n = w.total, k = marks.length;
    if (n == 0) return;
    final slot = math.min(46.0, (size.width - 28) / n);
    final block = slot - 6;
    final left = (size.width - slot * n) / 2;
    final floor = size.height - 14;
    final t = w.verdict == null ? settled : w.sinceVerdict();
    final enter = w.sinceEnter();
    final streak = PlayShelf.streakOf(marks);
    final live = w.verdict == true && isStreakMoment(streak);
    final from = w.from?.call();
    double tall(bool right) => right ? block + 4 : block * .56;
    double midX(num i) {
      final x = left + slot * (i + .5);
      return rtl ? size.width - x : x;
    }

    // Runs of three or more are one bar.
    final runs = <(int, int)>[];
    for (var i = 0; i < k;) {
      var j = i;
      while (j < k && marks[j]) {
        j++;
      }
      if (j - i >= 3) runs.add((i, j - i));
      i = math.max(j, i + 1);
    }
    bool locked((int, int) run) {
      if (run.$1 + run.$2 != k || w.verdict != true) return true;
      return live ? t > streakLockMs : t > 560;
    }

    for (var i = k; i < n; i++) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(midX(i), floor - 2.5),
            width: block * .6,
            height: 5,
          ),
          const Radius.circular(3),
        ),
        Paint()..color = tone.outline ?? tone.well,
      );
    }

    final barred = {
      for (final run in runs)
        if (locked(run))
          for (var i = 0; i < run.$2; i++) run.$1 + i,
    };
    for (var i = 0; i < k; i++) {
      if (!barred.contains(i)) {
        _block(canvas, i, t, block, midX(i), floor, tall(marks[i]), from, live);
      }
    }
    for (final run in runs) {
      if (!locked(run)) continue;
      final squash = live && run == runs.last
          ? squashOf(t, streakLockMs, 1.4)
          : 0.0;
      final mid = midX(run.$1 + (run.$2 - 1) / 2);
      final h = (block + 4) * (1 - squash * .13);
      final wide = (slot * run.$2 - 6) * (1 + squash * .06);
      final rect = Rect.fromLTWH(mid - wide / 2, floor - h, wide, h);
      paintSlab(canvas, rect, PlayTone.pop, 6, block * .28, tone.outline);
      final text = TextPainter(
        text: TextSpan(
          text: '×${run.$2}',
          style: figure.copyWith(fontSize: block * .52),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      text.paint(
        canvas,
        rect.center - Offset(text.width / 2, text.height / 2 + 3),
      );
      text.dispose();
    }

    // Dot stands on the next free place, or on the last block.
    final dot = math.min(48.0, slot * .98);
    Offset stand(int i) => i < n
        ? Offset(midX(i), floor)
        : Offset(midX(n - 1), floor - tall(marks.last) + 2);
    final good = w.verdict == true, bad = w.verdict == false;
    final p = seg(t, 110, 430, Curves.easeInOut);
    final at = k == 0 ? stand(0) : Offset.lerp(stand(k - 1), stand(k), p)!;
    var feet = at - Offset(0, (bad ? 12 : 46) * math.sin(p * math.pi));
    var squash =
        (t < 110 ? .6 * math.sin(math.max(0, t) / 110 * math.pi) : 0.0) +
        squashOf(t, 430, .9);
    if (runs.isNotEmpty && runs.last.$1 + runs.last.$2 == k) {
      final run = runs.last;
      final top = Offset(midX(run.$1 + (run.$2 - 1) / 2), floor - block - 2);
      if (live && t > streakLockMs - 40) {
        final q = seg(
          t,
          streakLockMs - 40,
          streakLockMs + 240,
          Curves.easeInOut,
        );
        feet =
            Offset.lerp(stand(k), top, q)! -
            Offset(0, 30 * math.sin(q * math.pi));
        squash = squashOf(t, streakLockMs + 240, 1);
      } else if (w.verdict == null && isStreakMoment(streak)) {
        final q = seg(enter, 0, 280, Curves.easeInOut);
        feet =
            Offset.lerp(top, stand(k), q)! -
            Offset(0, 22 * math.sin(q * math.pi));
        squash = squashOf(enter, 280, .8);
      }
    }
    // One blink as a board arrives; nothing loops.
    final blink = enter > 420 && enter < 600
        ? math.sin((enter - 420) / 180 * math.pi)
        : 0.0;
    canvas
      ..save()
      ..translate(feet.dx, feet.dy);
    paintDot(
      canvas,
      dot,
      mood: good
          ? DotMood.happy
          : bad
          ? DotMood.sad
          : DotMood.watch,
      squash: squash,
      tilt: bad ? -.1 * seg(t, 100, 300) : 0,
      blink: blink,
      outline: tone.outline,
    );
    canvas.restore();
  }

  void _block(
    Canvas canvas,
    int i,
    double t,
    double block,
    double x,
    double floor,
    double h,
    Offset? from,
    bool live,
  ) {
    final right = w.marks[i];
    final last = i == w.marks.length - 1 && w.verdict != null;
    const go = 140.0, land = 500.0;
    var foot = Offset(x, floor);
    var squash = 0.0, turn = 0.0, scale = 1.0;
    if (last && !right) {
      // A miss rises from the floor; nothing crosses the answer.
      final up = seg(t, 180, 380, Curves.easeOut);
      if (up <= 0) return;
      scale = up;
    } else if (last && t < land + 420) {
      if (t < go) return;
      final p = seg(t, go, land);
      final start = from ?? Offset(x, floor - 190);
      foot = Offset(
        mix(start.dx, foot.dx, Curves.easeInOut.transform(p)),
        mix(start.dy + h / 2, foot.dy, p * p) -
            60 * math.sin(p * math.pi) * (1 - p * .4),
      );
      turn = (1 - p) * -1.4;
      scale = seg(t, go, go + 120, Curves.easeOut);
      squash = squashOf(t, land);
    }
    if (live) {
      // The three blocks jump in turn before they lock.
      final back = w.marks.length - 1 - i;
      if (back < PlayShelf.streakOf(w.marks)) {
        foot -= Offset(0, hopOf(t - land + 60 - 60.0 * (2 - back), 16));
      }
    }
    canvas
      ..save()
      ..translate(foot.dx, foot.dy)
      ..scale((1 + squash * .1) * scale, (1 - squash * .13) * scale)
      ..translate(0, -h / 2)
      ..rotate(turn);
    final rect = Rect.fromCenter(center: Offset.zero, width: block, height: h);
    final face = right ? tone.token : tone.well;
    paintSlab(canvas, rect, face, 5, block * (right ? .28 : .2), tone.outline);
    paintMark(
      canvas,
      rect.center - const Offset(0, 2.5),
      right ? block * .5 : block * .32,
      right,
      right ? PlayTone.onFace : tone.ink,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_ShelfPainter old) => true;
}

enum DotMood { watch, happy, sad, asleep }

/// The app's Dot, drawn flat with its feet at the origin so each part can
/// move with the answer.
void paintDot(
  Canvas canvas,
  double s, {
  DotMood mood = DotMood.watch,
  double squash = 0,
  double tilt = 0,
  double blink = 0,
  Color? outline,
}) {
  const white = Color(0xffffffff);
  canvas
    ..save()
    ..rotate(tilt)
    ..scale(1 + squash * .12, 1 - squash * .16);
  final body = RRect.fromRectAndRadius(
    Rect.fromLTWH(-s * .42, -s * .8, s * .84, s * .8),
    Radius.circular(s * .3),
  );
  final bulb = Offset(s * .27, -s * .82);
  if (outline != null) {
    canvas
      ..drawRRect(body.inflate(2), Paint()..color = outline)
      ..drawCircle(bulb, s * .1 + 2, Paint()..color = outline);
  }
  canvas
    ..drawRRect(body, Paint()..color = const Color(0xff6366f1))
    ..drawCircle(bulb, s * .1, Paint()..color = const Color(0xffffc800));
  final line = Paint()
    ..color = white
    ..strokeWidth = s * .06
    ..strokeCap = StrokeCap.round
    ..style = PaintingStyle.stroke;
  final eyeY = -s * .46;
  for (final x in [-s * .17, s * .17]) {
    switch (mood) {
      case DotMood.happy:
        canvas.drawArc(
          Rect.fromCircle(center: Offset(x, eyeY + s * .03), radius: s * .09),
          math.pi * 1.08,
          math.pi * .84,
          false,
          line,
        );
      case DotMood.asleep:
        canvas.drawArc(
          Rect.fromCircle(center: Offset(x, eyeY - s * .03), radius: s * .09),
          math.pi * .08,
          math.pi * .84,
          false,
          line,
        );
      case DotMood.watch || DotMood.sad:
        final open = (1 - blink).clamp(.12, 1.0);
        // Looking up at the board; down after a miss.
        final look = mood == DotMood.watch ? -s * .045 : s * .03;
        canvas
          ..drawOval(
            Rect.fromCenter(
              center: Offset(x, eyeY),
              width: s * .21,
              height: s * .23 * open,
            ),
            Paint()..color = white,
          )
          ..drawCircle(
            Offset(x, eyeY + look),
            open < .5 ? 0 : s * .06,
            Paint()..color = const Color(0xff1e1b4b),
          );
    }
  }
  final mouth = Rect.fromCircle(
    center: Offset(0, mood == DotMood.sad ? -s * .13 : -s * .27),
    radius: s * .09,
  );
  if (mood == DotMood.happy) {
    canvas.drawArc(mouth, 0, math.pi, true, Paint()..color = white);
  } else {
    canvas.drawArc(
      mouth,
      mood == DotMood.sad ? math.pi * 1.15 : math.pi * .15,
      math.pi * .7,
      false,
      line..strokeWidth = s * .05,
    );
  }
  canvas.restore();
}

/// Dot on its own, for the pause screen.
class PlayDot extends StatelessWidget {
  const PlayDot({super.key, this.mood = DotMood.watch, this.size = 72});

  final DotMood mood;
  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(
      size: Size.square(size),
      painter: _DotPainter(mood, PlayTheme.of(context).outline),
    ),
  );
}

class _DotPainter extends CustomPainter {
  const _DotPainter(this.mood, this.outline);

  final DotMood mood;
  final Color? outline;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.translate(size.width / 2, size.height);
    paintDot(canvas, size.width, mood: mood, outline: outline);
  }

  @override
  bool shouldRepaint(_DotPainter old) =>
      old.mood != mood || old.outline != outline;
}
