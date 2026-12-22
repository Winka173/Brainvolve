/// Second round of in-game looks: colour sets, the app's own characters and
/// the drawing shared by option 1 ("Mảng màu") and option 2 ("Khối nổi").
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core.dart';

/// Reserved for verdicts, the same in every colour set.
const rightInk = Color(0xff167a3e);
const wrongInk = Color(0xffcf342f);
const dotBody = Color(0xff6366f1);
const headBone = Color(0xfffff1c4);

/// One game's colours, used together on every screen of that game.
class Look {
  const Look({
    required this.ground,
    required this.onGround,
    required this.well,
    required this.panel,
    required this.onPanel,
    required this.cells,
    required this.glyph,
    required this.glyph2,
    required this.lit,
    required this.onLit,
    required this.pop,
    required this.onPop,
    required this.pieces,
    required this.onPieces,
    required this.hud,
    required this.onHud,
    this.token,
  });

  /// Behind everything; [well] is an empty place in it.
  final Color ground, onGround, well;

  /// The second big block: the question (option 1), the stage (option 2).
  final Color panel, onPanel;

  /// The board's own colour. Every cell of a board has the same one and it
  /// changes with the round, so it can never point at the answer.
  final List<Color> cells;
  final Color glyph, glyph2;

  /// A cell to remember.
  final Color lit, onLit;
  final Color pop, onPop;

  /// Letters and finished rounds, where colour is no clue.
  final List<Color> pieces;
  final Color onPieces;
  final Color hud, onHud;

  /// Set for the quiet frames (2C, 2D): everything round the board is flat and
  /// of one family, finished rounds share this colour, and only the pieces of
  /// the board are thick and bright.
  final Color? token;
  bool get calm => token != null;

  Color cell(int round) => cells[round % cells.length];
  Color piece(int i) => pieces[i % pieces.length];

  /// A finished round on the stage or in the head: never the colour behind
  /// it, nor the streak's.
  Color block(int i) {
    if (token case final one?) return one;
    final free = [
      for (final c in pieces)
        if (c != panel && c != pop && c != headBone) c,
    ];
    return free[i % free.length];
  }
}

const _navy = Color(0xff14213d);
const _white = Color(0xffffffff);
const _cream = Color(0xfffff3d6);

const lookNames = {
  '1A': 'Màu tươi, nền sáng',
  '1B': 'Màu in áp phích, nền tối',
  '2A': 'Màu biểu tượng, nền đậm',
  '2B': 'Khối đậm, nền nhạt',
  '2C': 'Khung trầm, nền tối',
  '2D': 'Khung trầm, nền sáng',
};

Look lookOf(String code, ProtoGame game) => switch (code) {
  '2C' => _quiet(
    _looks['2A']![game]!,
    ground: switch (game) {
      ProtoGame.odd => const Color(0xff17223b),
      ProtoGame.grid => const Color(0xff132c33),
      ProtoGame.word => const Color(0xff2e1c33),
    },
    onGround: const Color(0xfff5f1e8),
    well: switch (game) {
      ProtoGame.odd => const Color(0xff26334f),
      ProtoGame.grid => const Color(0xff213e47),
      ProtoGame.word => const Color(0xff432d48),
    },
    token: const Color(0xfff0e4c6),
    action: const Color(0xfff5f1e8),
    onAction: const Color(0xff17223b),
  ),
  '2D' => _quiet(
    _looks['2A']![game]!,
    ground: switch (game) {
      ProtoGame.odd => const Color(0xffeef1f6),
      ProtoGame.grid => const Color(0xffebf2f2),
      ProtoGame.word => const Color(0xfff5eef2),
    },
    onGround: _navy,
    well: switch (game) {
      ProtoGame.odd => const Color(0xffd9dfe9),
      ProtoGame.grid => const Color(0xffd2dfe0),
      ProtoGame.word => const Color(0xffe5d8df),
    },
    token: const Color(0xffbcc7d8),
    action: _navy,
    onAction: _white,
  ),
  _ => _looks[code]![game]!,
};

const _looks = <String, Map<ProtoGame, Look>>{
  // Icon colours on a cool white ground.
  '1A': {
    ProtoGame.odd: Look(
      ground: Color(0xfff3f6fb),
      onGround: _navy,
      well: Color(0xffdde5f0),
      panel: Color(0xffffc936),
      onPanel: _navy,
      cells: [Color(0xff7accff), Color(0xffffb072), Color(0xffc9b8ff)],
      glyph: _navy,
      glyph2: Color(0xff2b4bb8),
      lit: _navy,
      onLit: Color(0xffffc936),
      pop: Color(0xffff8a1f),
      onPop: _navy,
      pieces: [Color(0xff7accff), Color(0xffffb072), Color(0xffc9b8ff)],
      onPieces: _navy,
      hud: _navy,
      onHud: _white,
    ),
    ProtoGame.grid: Look(
      ground: Color(0xfff3f6fb),
      onGround: _navy,
      well: Color(0xffdde5f0),
      panel: Color(0xffffb072),
      onPanel: _navy,
      cells: [Color(0xff93e3ea), Color(0xffffdc73), Color(0xffb5dcff)],
      glyph: _navy,
      glyph2: Color(0xff2b4bb8),
      lit: Color(0xff2440a8),
      onLit: Color(0xffffc936),
      pop: Color(0xffffc936),
      onPop: _navy,
      pieces: [Color(0xff93e3ea), Color(0xffffb072), Color(0xffffc936)],
      onPieces: _navy,
      hud: _navy,
      onHud: _white,
    ),
    ProtoGame.word: Look(
      ground: Color(0xfff3f6fb),
      onGround: _navy,
      well: Color(0xffdde5f0),
      panel: Color(0xffffa6cb),
      onPanel: _navy,
      cells: [Color(0xffffc936)],
      glyph: _navy,
      glyph2: Color(0xff2b4bb8),
      lit: _navy,
      onLit: Color(0xffffc936),
      pop: Color(0xffffc936),
      onPop: _navy,
      pieces: [
        Color(0xffffc936),
        Color(0xff7accff),
        Color(0xffffb072),
        Color(0xffc9b8ff),
        Color(0xff93e3ea),
        Color(0xffffe39a),
      ],
      onPieces: _navy,
      hud: _navy,
      onHud: _white,
    ),
  },
  // Print colours of old game posters on dark paper.
  '1B': {
    ProtoGame.odd: Look(
      ground: Color(0xff10203a),
      onGround: _cream,
      well: Color(0xff22365a),
      panel: Color(0xffe8b33f),
      onPanel: Color(0xff10203a),
      cells: [Color(0xfff2e3c2), Color(0xff9cc9d6), Color(0xffe9b98f)],
      glyph: Color(0xff10203a),
      glyph2: Color(0xff2f5f86),
      lit: Color(0xffe8b33f),
      onLit: Color(0xff10203a),
      pop: Color(0xffef8a3c),
      onPop: Color(0xff10203a),
      pieces: [Color(0xfff2e3c2), Color(0xff9cc9d6), Color(0xffe9b98f)],
      onPieces: Color(0xff10203a),
      hud: _cream,
      onHud: Color(0xff10203a),
    ),
    ProtoGame.grid: Look(
      ground: Color(0xff0c2b36),
      onGround: _cream,
      well: Color(0xff1b4452),
      panel: Color(0xfff0b7a4),
      onPanel: Color(0xff0c2b36),
      cells: [Color(0xff2f7488), Color(0xff4f6596), Color(0xff7c5f86)],
      glyph: _cream,
      glyph2: Color(0xffe8b33f),
      lit: Color(0xfff6dfa4),
      onLit: Color(0xff0c2b36),
      pop: Color(0xffe8b33f),
      onPop: Color(0xff0c2b36),
      pieces: [Color(0xfff6dfa4), Color(0xff8cc6cf), Color(0xfff0b7a4)],
      onPieces: Color(0xff0c2b36),
      hud: _cream,
      onHud: Color(0xff0c2b36),
    ),
    ProtoGame.word: Look(
      ground: Color(0xff34172f),
      onGround: _cream,
      well: Color(0xff54304d),
      panel: Color(0xff9cc9d6),
      onPanel: Color(0xff34172f),
      cells: [Color(0xffe8b33f)],
      glyph: Color(0xff34172f),
      glyph2: Color(0xff34172f),
      lit: Color(0xffe8b33f),
      onLit: Color(0xff34172f),
      pop: Color(0xffe8b33f),
      onPop: Color(0xff34172f),
      pieces: [
        Color(0xffe8b33f),
        Color(0xfff2e3c2),
        Color(0xffeda9b6),
        Color(0xff9cc9d6),
        Color(0xffe9b98f),
        Color(0xffcdb6dc),
      ],
      onPieces: Color(0xff34172f),
      hud: _cream,
      onHud: Color(0xff34172f),
    ),
  },
  // The app icon's blocks on a saturated ground.
  '2A': {
    ProtoGame.odd: Look(
      ground: Color(0xff1f5fd0),
      onGround: _white,
      well: Color(0xff17469c),
      panel: Color(0xffffb45c),
      onPanel: _navy,
      cells: [Color(0xffffd23f), Color(0xffa9e0ff), Color(0xfffff1c4)],
      glyph: _navy,
      glyph2: _navy,
      lit: Color(0xffffd23f),
      onLit: _navy,
      pop: Color(0xffffd23f),
      onPop: _navy,
      pieces: [Color(0xffa9e0ff), Color(0xffd9b8ff), Color(0xffa5ece6)],
      onPieces: _navy,
      hud: Color(0xfffff1c4),
      onHud: _navy,
    ),
    ProtoGame.grid: Look(
      ground: Color(0xff0b7285),
      onGround: _white,
      well: Color(0xff075463),
      panel: Color(0xffffd23f),
      onPanel: _navy,
      cells: [Color(0xffbdeef0), Color(0xfffff1c4), Color(0xffffd9b0)],
      glyph: _navy,
      glyph2: _navy,
      lit: Color(0xffff9a2e),
      onLit: _navy,
      pop: Color(0xffff9a2e),
      onPop: _navy,
      pieces: [Color(0xffbdeef0), Color(0xffffb072), Color(0xffd9b8ff)],
      onPieces: _navy,
      hud: Color(0xfffff1c4),
      onHud: _navy,
    ),
    ProtoGame.word: Look(
      ground: Color(0xffa82a72),
      onGround: _white,
      well: Color(0xff7c1b53),
      panel: Color(0xff9ad8ff),
      onPanel: _navy,
      cells: [Color(0xffffd23f)],
      glyph: _navy,
      glyph2: _navy,
      lit: Color(0xffffd23f),
      onLit: _navy,
      pop: Color(0xffffd23f),
      onPop: _navy,
      pieces: [
        Color(0xffffd23f),
        Color(0xff9ad8ff),
        Color(0xffffab5c),
        Color(0xfffff1c4),
        Color(0xffd9b8ff),
        Color(0xffa5ece6),
      ],
      onPieces: _navy,
      hud: Color(0xfffff1c4),
      onHud: _navy,
    ),
  },
  // Deep pieces with light faces on a pale ground.
  '2B': {
    ProtoGame.odd: Look(
      ground: Color(0xffcfe8ff),
      onGround: _navy,
      well: Color(0xffa9cdee),
      panel: Color(0xffffc24a),
      onPanel: _navy,
      cells: [Color(0xff1f4fc0), Color(0xff0c6478), Color(0xff7a3591)],
      glyph: Color(0xffffe9a8),
      glyph2: Color(0xffffe9a8),
      lit: Color(0xffffc24a),
      onLit: _navy,
      pop: Color(0xffff8f2e),
      onPop: _navy,
      pieces: [Color(0xff1f4fc0), Color(0xff0c6478), Color(0xff7a3591)],
      onPieces: _white,
      hud: _navy,
      onHud: _white,
    ),
    ProtoGame.grid: Look(
      ground: Color(0xffffe0bd),
      onGround: Color(0xff0b3642),
      well: Color(0xfff0c08c),
      panel: Color(0xff8fdbe0),
      onPanel: Color(0xff0b3642),
      cells: [Color(0xff0f6b7c), Color(0xff2a4d9b), Color(0xff6d3f80)],
      glyph: Color(0xffffe9a8),
      glyph2: Color(0xffffe9a8),
      lit: Color(0xffffcb3d),
      onLit: Color(0xff0b3642),
      pop: Color(0xffffcb3d),
      onPop: Color(0xff0b3642),
      pieces: [Color(0xff0f6b7c), Color(0xff2a4d9b), Color(0xff6d3f80)],
      onPieces: _white,
      hud: Color(0xff0b3642),
      onHud: _white,
    ),
    ProtoGame.word: Look(
      ground: Color(0xffffd8e6),
      onGround: Color(0xff3d1033),
      well: Color(0xfff0aecb),
      panel: Color(0xffffc936),
      onPanel: Color(0xff3d1033),
      cells: [Color(0xff9c1f66)],
      glyph: _white,
      glyph2: _white,
      lit: Color(0xffffc936),
      onLit: Color(0xff3d1033),
      pop: Color(0xffff8f2e),
      onPop: Color(0xff3d1033),
      pieces: [
        Color(0xff9c1f66),
        Color(0xff1f4fc0),
        Color(0xff9a4a00),
        Color(0xff0c6478),
        Color(0xff6b3a99),
        Color(0xff2b3a67),
      ],
      onPieces: _white,
      hud: Color(0xff3d1033),
      onHud: _white,
    ),
  },
};

/// 2A's pieces, unchanged, in a quiet frame.
Look _quiet(
  Look base, {
  required Color ground,
  required Color onGround,
  required Color well,
  required Color token,
  required Color action,
  required Color onAction,
}) => Look(
  ground: ground,
  onGround: onGround,
  well: well,
  panel: ground,
  onPanel: onGround,
  cells: base.cells,
  glyph: base.glyph,
  glyph2: base.glyph2,
  lit: base.lit,
  onLit: base.onLit,
  pop: base.pop,
  onPop: base.onPop,
  pieces: base.pieces,
  onPieces: base.onPieces,
  hud: action,
  onHud: onAction,
  token: token,
);

/// The darker side of a thick piece.
Color edgeOf(Color c) {
  final h = HSLColor.fromColor(c);
  return h
      .withLightness(h.lightness * (h.lightness > .6 ? .74 : .64))
      .withSaturation(h.saturation * (h.lightness > .6 ? .72 : 1))
      .toColor();
}

/// A piece that is out of play: towards the ground, still readable.
Color rest(Color c, Color ground, [double p = 1]) =>
    Color.lerp(c, ground, .58 * p)!;

// Motion --------------------------------------------------------------------

double lerp(double a, double b, double t) => a + (b - a) * t;

/// Falls in from above. 1 = up, 0 = in place.
double dropOf(double t, [double ms = 230]) => t <= 0
    ? 1
    : t < ms
    ? 1 - math.pow(t / ms, 2).toDouble()
    : 0;

/// Squash after a landing at [at]; 0 when still.
double squashOf(double t, double at, [double size = 1]) {
  final x = t - at;
  if (x <= 0 || x > 420) return 0;
  return size * math.exp(-x / 95) * math.cos(x / 420 * math.pi * 4.2);
}

/// Height of a hop with a short dip first; lands at 360 ms.
double hopOf(double t, double height) {
  if (t <= 0 || t >= 360) return 0;
  if (t < 60) return -5 * math.sin(t / 60 * math.pi / 2);
  final x = (t - 60) / 300;
  return height * 4 * x * (1 - x) - 5 * (1 - x) * (x < .1 ? 1 : 0);
}

double rattleOf(double t) => t <= 0 || t > 420
    ? 0
    : math.sin(t / 420 * math.pi * 7) * math.exp(-t / 210) * .11;

bool isMilestone(int streak) => streak == 3 || (streak > 3 && streak % 5 == 0);

/// Ms into the streak moment; -1 before it. With motion off it is whole at
/// once, after the verdict has had time to be read.
double comboMs(FlowState f) => f.still && f.sinceCombo > 0 ? 1e6 : f.sinceCombo;

/// Sessions for the films: one streak, one miss, then the result.
Session sampleV2(ProtoGame game) => switch (game) {
  ProtoGame.odd => Session(
    total: 6,
    history: [true, false, true],
    timeLeftMs: 6900,
  ),
  ProtoGame.grid => Session(
    total: 6,
    history: [true, false, true, true],
    timeLeftMs: 5900,
  ),
  ProtoGame.word => Session(
    total: 6,
    history: [true, false, true, true],
    timeLeftMs: 6900,
  ),
};

/// Why the odd one is odd, shown after a miss.
const oddWhy = [
  'Ô này khác hình',
  'Ô này khác số hình',
  'Ô này rỗng ruột',
  'Ô này khác hình',
];

// Glyphs --------------------------------------------------------------------

/// One to three shapes, stacked down a tall cell so they can be large.
/// [split] paints half of every solid shape in [second] (option 1);
/// [raise] gives every shape its own thick side (option 2).
class BigGlyphs extends CustomPainter {
  const BigGlyphs(
    this.tile,
    this.color, {
    this.second,
    this.raise = 0,
    this.scale = 1,
  });

  final OddTile tile;
  final Color color;
  final Color? second;
  final double raise;
  final double scale;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final c = size.center(Offset.zero);
    final tall = h > w * 1.25;
    late double r;
    late final List<Offset> spots;
    if (tall) {
      r = math.min(
        w * [.36, .3, .235][tile.count - 1],
        h * [.3, .185, .13][tile.count - 1],
      );
      // Diamonds are taller than the others.
      if (tile.shape == Glyph.diamond) r *= .9;
      if (raise > 0) r *= .94;
      final pitch =
          r * (tile.shape == Glyph.diamond ? 2.62 : 2.36) + raise * 1.3;
      spots = [
        for (var i = 0; i < tile.count; i++)
          Offset(0, (i - (tile.count - 1) / 2) * pitch),
      ];
    } else {
      final s = size.shortestSide;
      r = s * [.33, .19, .18][tile.count - 1];
      spots = switch (tile.count) {
        1 => const [Offset.zero],
        2 => [Offset(-s * .23, 0), Offset(s * .23, 0)],
        _ => [
          Offset(0, -s * .22),
          Offset(-s * .24, s * .2),
          Offset(s * .24, s * .2),
        ],
      };
    }
    final solid = tile.solid;
    final weight = r * .36;
    Paint pen(Color c) => Paint()
      ..color = c
      ..strokeJoin = StrokeJoin.round
      ..style = solid ? PaintingStyle.fill : PaintingStyle.stroke
      ..strokeWidth = weight;
    for (final spot in spots) {
      final at = c + spot * scale;
      final path = glyphPath(
        tile.shape,
        at,
        (solid ? r : r - weight / 2) * scale,
      );
      if (raise > 0) {
        // A dark shape gets a lighter side, or a circle would read as an oval.
        final side = color.computeLuminance() < .1
            ? Color.lerp(color, const Color(0xffffffff), .3)!
            : edgeOf(color);
        extrude(canvas, path, -raise / 2, raise, pen(side));
      }
      canvas.drawPath(path.shift(Offset(0, -raise / 2)), pen(color));
      if (second != null) {
        // The right half in the second tone, like a two-colour print.
        canvas
          ..save()
          ..clipRect(Rect.fromLTRB(at.dx, 0, w, h))
          ..drawPath(path, pen(second!))
          ..restore();
      }
    }
  }

  @override
  bool shouldRepaint(BigGlyphs old) =>
      old.tile != tile ||
      old.color != color ||
      old.second != second ||
      old.scale != scale;
}

/// The side of a thick shape: the shape swept straight down.
void extrude(Canvas canvas, Path path, double from, double to, Paint paint) {
  for (var y = to; y > from; y -= 1) {
    canvas.drawPath(path.shift(Offset(0, y)), paint);
  }
}

class SparkPainter extends CustomPainter {
  const SparkPainter(this.color, {this.hollow = false, this.turn = 0});

  final Color color;
  final bool hollow;
  final double turn;

  @override
  void paint(Canvas canvas, Size size) {
    final r = size.shortestSide / 2;
    canvas
      ..save()
      ..translate(size.width / 2, size.height / 2)
      ..rotate(turn)
      ..drawPath(
        sparkPath(Offset.zero, hollow ? r * .84 : r),
        Paint()
          ..color = color
          ..strokeWidth = r * .2
          ..strokeJoin = StrokeJoin.round
          ..style = hollow ? PaintingStyle.stroke : PaintingStyle.fill,
      )
      ..restore();
  }

  @override
  bool shouldRepaint(SparkPainter old) =>
      old.color != color || old.hollow != hollow || old.turn != turn;
}

/// A tick or a cross on its own small shape.
class Badge2 extends StatelessWidget {
  const Badge2(this.right, this.t, {super.key, this.size = 40});

  final bool right;
  final double t;
  final double size;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: right ? rightInk : wrongInk,
        borderRadius: BorderRadius.circular(size * (right ? .5 : .22)),
      ),
      child: Padding(
        padding: EdgeInsets.all(size * .2),
        child: CustomPaint(painter: MarkPainter(right, t, _white, width: .2)),
      ),
    ),
  );
}

// Dot -----------------------------------------------------------------------

enum DotMood { watch, happy, sad }

/// The app's Dot, redrawn flat so each part can move with the answer.
class DotPainter extends CustomPainter {
  const DotPainter({
    this.mood = DotMood.watch,
    this.look = Offset.zero,
    this.squash = 0,
    this.tilt = 0,
    this.blink = 0,
    this.outline,
  });

  final DotMood mood;

  /// Where the eyes point, each axis -1..1.
  final Offset look;
  final double squash;
  final double tilt;
  final double blink;

  /// Keeps Dot apart from a ground close to its own colour.
  final Color? outline;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    canvas
      ..save()
      ..translate(s / 2, size.height)
      ..rotate(tilt)
      ..scale(1 + squash * .12, 1 - squash * .16);
    final body = RRect.fromRectAndRadius(
      Rect.fromLTWH(-s * .42, -s * .8, s * .84, s * .8),
      Radius.circular(s * .3),
    );
    if (outline != null) {
      canvas
        ..drawRRect(body.inflate(s * .05), Paint()..color = outline!)
        ..drawCircle(
          Offset(s * .27, -s * .82),
          s * .15,
          Paint()..color = outline!,
        );
    }
    canvas
      ..drawRRect(body, Paint()..color = dotBody)
      ..drawCircle(
        Offset(s * .27, -s * .82),
        s * .1,
        Paint()..color = const Color(0xffffc800),
      );
    final line = Paint()
      ..color = _white
      ..strokeWidth = s * .06
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    final eyeY = -s * .46;
    for (final x in [-s * .17, s * .17]) {
      if (mood == DotMood.happy) {
        canvas.drawArc(
          Rect.fromCircle(center: Offset(x, eyeY + s * .03), radius: s * .09),
          math.pi * 1.08,
          math.pi * .84,
          false,
          line,
        );
      } else {
        final open = (1 - blink).clamp(.12, 1.0);
        canvas
          ..drawOval(
            Rect.fromCenter(
              center: Offset(x, eyeY),
              width: s * .21,
              height: s * .23 * open,
            ),
            Paint()..color = _white,
          )
          ..drawCircle(
            Offset(x, eyeY) + Offset(look.dx * s * .045, look.dy * s * .05),
            s * .06 * (open < .5 ? 0 : 1),
            Paint()..color = const Color(0xff1e1b4b),
          );
      }
    }
    final mouth = Rect.fromCircle(
      center: Offset(0, mood == DotMood.sad ? -s * .13 : -s * .27),
      radius: s * .09,
    );
    if (mood == DotMood.happy) {
      canvas.drawArc(mouth, 0, math.pi, true, Paint()..color = _white);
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

  @override
  bool shouldRepaint(DotPainter old) =>
      old.mood != mood ||
      old.look != look ||
      old.squash != squash ||
      old.tilt != tilt ||
      old.blink != blink;
}

/// A look direction from one point to another.
Offset gaze(Offset from, Offset? to) {
  if (to == null) return Offset.zero;
  final d = to - from;
  return d.distance < 1 ? Offset.zero : d / d.distance;
}

/// A slow blink every 3.2 s.
double blinkAt(double now) {
  final x = now % 3200;
  return x > 180 ? 0 : math.sin(x / 180 * math.pi);
}

// The icon's head -------------------------------------------------------------

/// The profile from the app icon in a box 312 wide and 312 high.
Path headPath(Size size) {
  final k = size.width / 312;
  const ox = 100.0, oy = 97.0;
  Offset p(double x, double y) => Offset((x - ox) * k, (y - oy) * k);
  final path = Path();
  void c(double a, double b, double d, double e, double f, double g) {
    final u = p(a, b), v = p(d, e), w = p(f, g);
    path.cubicTo(u.dx, u.dy, v.dx, v.dy, w.dx, w.dy);
  }

  void l(double x, double y) => path.lineTo(p(x, y).dx, p(x, y).dy);
  path.moveTo(p(152, 400).dx, p(152, 400).dy);
  l(162, 356);
  c(163, 349, 160, 344, 154, 340);
  c(120, 316, 100, 278, 100, 236);
  c(100, 156, 163, 97, 243, 97);
  c(318, 97, 376, 148, 380, 214);
  c(381, 236, 411, 258, 412, 274);
  c(412, 288, 386, 288, 386, 300);
  l(386, 326);
  c(386, 351, 370, 366, 346, 366);
  l(304, 366);
  c(291, 366, 284, 373, 284, 386);
  l(284, 398);
  c(284, 405, 280, 409, 273, 409);
  l(160, 409);
  c(154, 409, 151, 405, 152, 400);
  return path..close();
}

class HeadPainter extends CustomPainter {
  const HeadPainter(this.face, this.depth);

  final Color face;
  final double depth;

  @override
  void paint(Canvas canvas, Size size) {
    final path = headPath(size);
    extrude(canvas, path, 0, depth, Paint()..color = edgeOf(face));
    canvas.drawPath(path, Paint()..color = face);
  }

  @override
  bool shouldRepaint(HeadPainter old) => old.face != face || old.depth != depth;
}
