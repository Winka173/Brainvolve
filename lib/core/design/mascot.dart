import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'motion.dart';

enum MascotMood { hello, happy, cheer }

/// "Dot", an abstract rounded shape with two eyes, drawn in code to match
/// the Flat Candy art. It reacts once when it appears (a nod, a hop or a
/// jump) and then rests, so screens settle.
class Mascot extends StatelessWidget {
  const Mascot({super.key, this.mood = MascotMood.hello, this.size = 56});

  final MascotMood mood;
  final double size;

  @override
  Widget build(BuildContext context) {
    final still = Motion.still(context);
    return ExcludeSemantics(
      child: TweenAnimationBuilder<double>(
        key: ValueKey(mood),
        tween: Tween(begin: still ? 1 : 0, end: 1),
        duration: still
            ? Duration.zero
            : Duration(milliseconds: mood == MascotMood.cheer ? 900 : 650),
        builder: (context, t, _) => SizedBox.square(
          dimension: size,
          child: CustomPaint(painter: _MascotPainter(mood, t)),
        ),
      ),
    );
  }
}

class _MascotPainter extends CustomPainter {
  _MascotPainter(this.mood, this.t);

  final MascotMood mood;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    // One reaction: hello tilts, happy hops, cheer jumps twice.
    final wave = math.sin(t * math.pi * (mood == MascotMood.cheer ? 2 : 1));
    final lift = switch (mood) {
      MascotMood.hello => 0.0,
      MascotMood.happy => wave.abs() * s * .1,
      MascotMood.cheer => wave.abs() * s * .16,
    };
    final tilt = mood == MascotMood.hello ? wave * .18 : 0.0;
    canvas.save();
    canvas.translate(s / 2, s * .55 - lift);
    canvas.rotate(tilt);
    final body = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset.zero, width: s * .78, height: s * .7),
      Radius.circular(s * .3),
    );
    canvas.drawRRect(
      body.shift(Offset(0, s * .05)),
      Paint()..color = const Color(0x22000000),
    );
    canvas.drawRRect(body, Paint()..color = const Color(0xff6366f1));
    canvas.drawCircle(
      Offset(s * .26, -s * .3),
      s * .09,
      Paint()..color = const Color(0xffffc800),
    );
    final eye = Paint()
      ..color = Colors.white
      ..strokeWidth = s * .06
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    for (final x in [-s * .14, s * .14]) {
      if (mood == MascotMood.hello) {
        canvas.drawCircle(
          Offset(x, -s * .04),
          s * .055,
          Paint()..color = Colors.white,
        );
      } else {
        // Smiling eyes: small upward arcs.
        canvas.drawArc(
          Rect.fromCircle(center: Offset(x, -s * .01), radius: s * .07),
          math.pi * 1.1,
          math.pi * .8,
          false,
          eye,
        );
      }
    }
    canvas.drawArc(
      Rect.fromCircle(center: Offset(0, s * .08), radius: s * .1),
      math.pi * .15,
      math.pi * .7,
      false,
      eye..strokeWidth = s * .05,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_MascotPainter old) => old.t != t || old.mood != mood;
}
