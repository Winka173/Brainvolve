import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import 'motion.dart';
import 'rive_art.dart';

enum MascotMood { hello, happy, cheer, sad, attention, thinking }

/// "Dot", an abstract rounded shape with two eyes, drawn in code to match
/// the Flat Candy art. It reacts once when it appears, its eyes follow the
/// player's finger, and when [interactive] a tap makes it hop and say a
/// short line (five quick taps make it flip). Everything rests afterwards.
class Mascot extends StatefulWidget {
  const Mascot({
    super.key,
    this.mood = MascotMood.hello,
    this.size = 56,
    this.interactive = false,
    this.sign,
  });

  final MascotMood mood;
  final double size;
  final bool interactive;

  /// Optional short text on a little sign the mascot holds.
  final String? sign;

  @override
  State<Mascot> createState() => _MascotState();
}

class _MascotState extends State<Mascot> {
  var _taps = 0;
  var _burst = 0;
  DateTime? _lastTap;
  String? _line;
  Offset _look = Offset.zero;

  @override
  void initState() {
    super.initState();
    GestureBinding.instance.pointerRouter.addGlobalRoute(_watch);
  }

  @override
  void dispose() {
    GestureBinding.instance.pointerRouter.removeGlobalRoute(_watch);
    super.dispose();
  }

  // Eyes turn toward wherever the player touches the screen.
  void _watch(PointerEvent event) {
    if (event is! PointerDownEvent || !mounted) return;
    final box = context.findRenderObject() as RenderBox?;
    if (box == null || !box.attached || !box.hasSize) return;
    final centre = box.localToGlobal(box.size.center(Offset.zero));
    final d = event.position - centre;
    final look = d.distance == 0 ? Offset.zero : d / d.distance;
    if (look != _look) setState(() => _look = look);
  }

  void _tap(AppLocalizations copy) {
    final now = DateTime.now();
    final quick =
        _lastTap != null &&
        now.difference(_lastTap!) < const Duration(milliseconds: 600);
    _lastTap = now;
    final lines = [
      copy.mascotSay1,
      copy.mascotSay2,
      copy.mascotSay3,
      copy.mascotSay4,
      copy.mascotSay5,
      copy.mascotSay6,
      copy.mascotSay7,
      copy.mascotSay8,
      copy.mascotSay9,
      copy.mascotSay10,
      copy.mascotSay11,
      copy.mascotSay12,
      copy.mascotSay13,
      copy.mascotSay14,
    ];
    // On a holiday the first tap of the day greets you for it.
    final holiday = mascotHoliday(copy, now);
    if (holiday != null && _taps == 0) {
      setState(() {
        _burst = 1;
        _taps++;
        _line = holiday;
      });
      return;
    }
    setState(() {
      _burst = quick ? _burst + 1 : 1;
      _taps++;
      _line = lines[_taps % lines.length];
    });
  }

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final still = Motion.still(context);
    final flip = _burst >= 5;
    final mood = _taps > 0 ? MascotMood.happy : widget.mood;
    final body = TweenAnimationBuilder<double>(
      key: ValueKey('${widget.mood}-$_taps'),
      tween: Tween(begin: still ? 1 : 0, end: 1),
      duration: still
          ? Duration.zero
          : Duration(
              milliseconds: flip
                  ? 900
                  : mood == MascotMood.cheer
                  ? 900
                  : 650,
            ),
      builder: (context, t, _) => Transform.rotate(
        angle: flip ? t * math.pi * 2 : 0,
        child: SizedBox.square(
          dimension: widget.size,
          child: CustomPaint(
            painter: _MascotPainter(
              _taps > 0 ? MascotMood.cheer : mood,
              t,
              still ? Offset.zero : _look,
            ),
          ),
        ),
      ),
    );
    // With the Rive runtime, Dot is played by "Gummo" (charmotion, CC BY
    // 4.0); the code-drawn shape stays as its fallback.
    final rive = SizedBox.square(
      dimension: widget.size,
      child: RiveArt(
        asset: 'assets/rive/gummo.riv',
        stateMachine: 'CharacterViewModelMachine',
        numbers: {
          'mood': switch (_taps > 0 ? MascotMood.cheer : mood) {
            MascotMood.hello => 2,
            MascotMood.happy || MascotMood.cheer => 1,
            MascotMood.sad => 4,
            MascotMood.attention || MascotMood.thinking => 9,
          },
        },
        booleans: const {'accents': true},
        fallback: body,
      ),
    );
    final speech = _line;
    return Semantics(
      button: widget.interactive,
      label: widget.interactive ? copy.mascotLabel : null,
      excludeSemantics: !widget.interactive,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.bottomCenter,
        children: [
          GestureDetector(
            onTap: widget.interactive ? () => _tap(copy) : null,
            child: rive,
          ),
          if (widget.sign case final sign?)
            Positioned(
              left: widget.size * .55,
              bottom: widget.size * .1,
              child: _Sign(text: sign),
            ),
          if (speech != null && widget.interactive)
            Positioned(
              bottom: widget.size + 4,
              right: 0,
              child: TweenAnimationBuilder<double>(
                key: ValueKey(_taps),
                tween: Tween(begin: 0, end: 1),
                duration: const Duration(milliseconds: 2200),
                builder: (context, t, child) => Opacity(
                  opacity: t < .12
                      ? t / .12
                      : t > .85
                      ? (1 - t) / .15
                      : 1,
                  child: child,
                ),
                onEnd: () {
                  if (mounted) setState(() => _line = null);
                },
                child: _Bubble(text: speech),
              ),
            ),
        ],
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Container(
      constraints: const BoxConstraints(maxWidth: 200),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 8)],
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: Color(0xff312e81),
          fontWeight: FontWeight.w700,
        ),
      ),
    ),
  );
}

class _Sign extends StatelessWidget {
  const _Sign({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => Transform.rotate(
    angle: -.08,
    child: Container(
      constraints: const BoxConstraints(maxWidth: 160),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xfffff7d6),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xfff59e0b), width: 2),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: Color(0xff92400e),
          fontWeight: FontWeight.w700,
          fontSize: 12,
        ),
      ),
    ),
  );
}

class _MascotPainter extends CustomPainter {
  _MascotPainter(this.mood, this.t, this.look);

  final MascotMood mood;
  final double t;
  final Offset look;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    // One reaction: hello tilts, happy hops, cheer jumps twice.
    final wave = math.sin(t * math.pi * (mood == MascotMood.cheer ? 2 : 1));
    final lift = switch (mood) {
      MascotMood.hello ||
      MascotMood.sad ||
      MascotMood.attention ||
      MascotMood.thinking => 0.0,
      MascotMood.happy => wave.abs() * s * .1,
      MascotMood.cheer => wave.abs() * s * .16,
    };
    final tilt = mood == MascotMood.hello || mood == MascotMood.sad
        ? wave * .18
        : 0.0;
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
    final gaze = look * s * .03;
    for (final x in [-s * .14, s * .14]) {
      if (mood == MascotMood.hello ||
          mood == MascotMood.sad ||
          mood == MascotMood.attention ||
          mood == MascotMood.thinking) {
        canvas.drawCircle(
          Offset(x, -s * .04),
          s * .07,
          Paint()..color = Colors.white,
        );
        canvas.drawCircle(
          Offset(x, -s * .04) +
              (mood == MascotMood.thinking ? Offset(s * .025, -s * .03) : gaze),
          s * .035,
          Paint()..color = const Color(0xff1e1b4b),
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
    if (mood == MascotMood.thinking) {
      // Thinking, not sad: a small flat mouth and thought dots rising.
      canvas.drawLine(
        Offset(-s * .06, s * .14),
        Offset(s * .06, s * .14),
        eye..strokeWidth = s * .05,
      );
      final dot = Paint()..color = const Color(0xff818cf8);
      for (var i = 0; i < 3; i++) {
        final appear = ((t * 3) - i).clamp(0.0, 1.0);
        canvas.drawCircle(
          Offset(s * (.3 + i * .08), -s * (.32 + i * .1)),
          s * (.03 + i * .012) * appear,
          dot,
        );
      }
      canvas.restore();
      return;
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
  bool shouldRepaint(_MascotPainter old) =>
      old.t != t || old.mood != mood || old.look != look;
}

/// A greeting for fixed-date holidays and approximate lunar festivals
/// (Lunar New Year and Mid-Autumn dates from a small table), or null.
String? mascotHoliday(AppLocalizations copy, DateTime day) {
  final md = day.month * 100 + day.day;
  if (md == 101) return copy.mascotNewYear;
  if (md >= 1224 && md <= 1225) return copy.mascotChristmas;
  const lunarNewYear = {2026: 217, 2027: 206, 2028: 126, 2029: 213, 2030: 203};
  const midAutumn = {2026: 925, 2027: 915, 2028: 1003, 2029: 922, 2030: 912};
  final tet = lunarNewYear[day.year];
  if (tet != null && md >= tet && md <= tet + 2) return copy.mascotLunarNewYear;
  if (midAutumn[day.year] == md) return copy.mascotMidAutumn;
  return null;
}
