import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../core/design/game_thumbnail.dart';
import '../../games/framework/game_definition.dart';
import '../../games/framework/play/play_motion.dart';
import '../../games/framework/play/play_piece.dart';
import '../../games/framework/play/play_shelf.dart';
import '../../games/framework/play/play_tone.dart';
import 'film_times.dart';

/// The ground of the app icon and the disc behind its head.
const filmIndigo = Color(0xff4338ca);
const _disc = Color(0xff6358dc);

const _film = 'assets/art/brand/welcome/film';
const _brand = 'assets/art/brand';

/// The games on the wall, by place; one place stays behind the skills.
const _wall = <GameDefinition?>[
  GameDefinition.water,
  GameDefinition.memory,
  GameDefinition.gearPuzzle,
  GameDefinition.trafficControl,
  GameDefinition.color,
  //
  GameDefinition.drumBeat,
  GameDefinition.cubeCounting,
  null,
  GameDefinition.hanoi,
  GameDefinition.kitchenManager,
  //
  GameDefinition.skyscrapers,
  GameDefinition.detectiveLogic,
  GameDefinition.tangram,
  GameDefinition.visualSnapshot,
  GameDefinition.riverWatch,
];

/// What the cards of the wall turn over to, in the same places.
const _wallBack = <GameDefinition?>[
  GameDefinition.pipeConnect,
  GameDefinition.trainDispatcher,
  GameDefinition.memoryPath,
  GameDefinition.numberTower,
  GameDefinition.logicGates,
  //
  GameDefinition.shapeAssembly,
  GameDefinition.objectRecall,
  null,
  GameDefinition.visualFilter,
  GameDefinition.bridgeBuilder,
  //
  GameDefinition.mateInOne,
  GameDefinition.lightsOut,
  GameDefinition.multiplication,
  GameDefinition.readingSprint,
  GameDefinition.mazeNavigation,
];

/// A day's plan of the app's own making: memory, numbers, puzzles.
const filmDay = [
  GameDefinition.memory,
  GameDefinition.addition,
  GameDefinition.water,
];

String _subject(GameDefinition game) => PopOutArt.subjectPath(game);

const _levels = [
  '$_brand/levels/tier-1.png',
  '$_brand/badges/skills.png',
  '$_brand/levels/tier-3.png',
  '$_brand/badges/perfect.png',
  '$_brand/levels/tier-5.png',
];

/// The ten skills, by their own pictures.
const _skills = SkillAxis.values;

/// The ways to play, with the marks they have in the app.
const _modes = <(IconData, Color)>[
  (Icons.today_rounded, Color(0xff9ad8ff)),
  (Icons.all_inclusive_rounded, Color(0xffa5ece6)),
  (Icons.flag_rounded, Color(0xffffab5c)),
  (Icons.center_focus_strong_rounded, Color(0xffd9b8ff)),
  (Icons.people_rounded, PlayTone.pop),
];

const _garden = 'assets/art/garden';

/// What comes up in the garden: where, how large, what, from which hit on.
const _plants = <(Offset, double, String, int)>[
  (Offset(0, 0), 60, 'fern', 0),
  (Offset(1, 1), 62, 'flowers', 1),
  (Offset(2, 0), 64, 'stone', 2),
  (Offset(3, 1), 60, 'fern', 3),
  (Offset(.5, 2), 140, 'pond_wide', 4),
  (Offset(3, 0), 62, 'flowers', 4),
  (Offset(3, 2), 62, 'stone', 4),
];

/// Everything the film draws.
final filmArt = <String>{
  for (final name in [
    'head',
    'block-blue',
    'block-yellow',
    'block-orange',
    'block-violet',
    'spark',
    'star',
    'flame-cold',
    'flame-warm',
    'flame-hot',
  ])
    '$_film/$name.webp',
  ..._levels,
  '$_brand/badges/hard.png',
  for (final skill in _skills) GameThumbnail.skillArt(skill),
  for (final name in ['fern', 'flowers', 'stone', 'pond_wide'])
    '$_garden/$name.webp',
  for (final game in [..._wall.nonNulls, ..._wallBack.nonNulls, ...filmDay])
    _subject(game),
};

const _blocks = [
  '$_film/block-blue.webp',
  '$_film/block-yellow.webp',
  '$_film/block-orange.webp',
  '$_film/block-orange.webp',
  '$_film/block-violet.webp',
  '$_film/block-blue.webp',
  '$_film/block-violet.webp',
  '$_film/block-blue.webp',
  '$_film/block-yellow.webp',
];

/// Small things that hang in the air: picture, place, size, turn, depth.
const _air = <(String, Offset, double, double, double)>[
  ('$_film/spark.webp', Offset(18, 34), 26, 0, 1.1),
  ('$_film/block-violet.webp', Offset(344, 66), 28, .3, .7),
  ('$_film/block-blue.webp', Offset(10, 208), 24, -.35, .8),
  ('$_film/star.webp', Offset(350, 236), 24, .2, 1),
  ('$_film/block-yellow.webp', Offset(-74, 96), 34, .5, .9),
  ('$_film/star.webp', Offset(-128, 250), 34, -.2, 1.3),
  ('$_film/spark.webp', Offset(-196, 60), 36, .1, .6),
  ('$_film/block-orange.webp', Offset(-226, 330), 30, -.4, 1),
  ('$_film/block-blue.webp', Offset(438, 130), 36, .4, 1.1),
  ('$_film/spark.webp', Offset(486, 296), 34, 0, .8),
  ('$_film/star.webp', Offset(548, 48), 32, .3, 1.2),
  ('$_film/block-violet.webp', Offset(590, 220), 32, -.3, .7),
];

/// Draws one frame of the welcome film from the clock alone.
class FilmPainter extends CustomPainter {
  FilmPainter({
    required this.clock,
    required this.images,
    required this.tones,
    required this.figure,
    required this.streak,
    required this.rtl,
    this.words = 0,
  }) : super(repaint: clock);

  /// 0 to 1 over [FilmTimes.total].
  final Animation<double> clock;
  final Map<String, ui.Image> images;

  /// The tones of the chapters' grounds.
  final List<PlayTone> tones;

  /// The chunky figure face of the games.
  final TextStyle figure;

  /// The streak in words for 1 to 7 days.
  final List<String> streak;
  final bool rtl;

  /// Where the words are: 0 below, 1 to the right, -1 to the left. Nothing
  /// that hangs in the air goes under them.
  final int words;

  late Canvas _canvas;
  final _texts = <(String, double, Color), TextPainter>{};

  static Color groundOf(int chapter, List<PlayTone> tones) =>
      chapter == 0 || chapter == FilmTimes.chapters - 1
      ? filmIndigo
      : tones[chapter].ground;

  @override
  void paint(Canvas canvas, Size size) {
    _canvas = canvas;
    final t = clock.value * FilmTimes.total;
    canvas
      ..save()
      ..scale(size.width / filmSize.width);
    final chapter = FilmTimes.chapterAt(t);
    _ground(t, chapter);
    _drift(t);
    switch (chapter) {
      case 0:
        _meet(t);
      case 1:
        _play(t);
      case 2:
        _choose(t);
      case 3:
        _day(t);
      case 4:
        _climb(t);
      case 5:
        _ways(t);
      case 6:
        _score(t);
      case 7:
        _plots(t);
      case 8:
        _grow(t);
    }
    canvas.restore();
  }

  // Scenery ------------------------------------------------------------------

  void _ground(double t, int chapter) {
    const all = Rect.fromLTRB(-4000, -4000, 4400, 4400);
    final color = groundOf(chapter, tones);
    if (chapter == 0) {
      _canvas.drawRect(all, Paint()..color = color);
      _iconDisc(headFirst, 1);
      return;
    }
    final start = FilmTimes.starts[chapter];
    final p = seg(t, start, start + 620, Curves.easeInQuad);
    if (p < 1) {
      _canvas.drawRect(all, Paint()..color = groundOf(chapter - 1, tones));
      // The last picture stays until the new ground covers it.
      switch (chapter) {
        case 1:
          _iconDisc(headFirst, 1);
          _head(headFirst, t, 0, (i) => i == 2 ? null : 0);
        case 3:
          _choose(t);
        case 4:
          _day(t);
        case 5:
          _climb(t);
        case 6:
          _ways(t);
        case 7:
          _score(t);
        case 8:
          _plots(t);
      }
      // The new ground spreads from the block.
      _canvas.drawCircle(
        blockAt(t).at,
        mix(10, 1500, p),
        Paint()..color = color,
      );
    } else {
      _canvas.drawRect(all, Paint()..color = color);
    }
    if (chapter == FilmTimes.chapters - 1) {
      _iconDisc(headLast, seg(t, start + 420, start + 900, Curves.easeOutBack));
    }
  }

  void _iconDisc(Rect head, double grown) {
    if (grown <= 0) return;
    _canvas.drawCircle(
      head.center,
      head.width * .66 * grown,
      Paint()..color = _disc,
    );
  }

  /// Blocks and stars in the air shift with each chapter, the near ones more.
  void _drift(double t) {
    var travel = 0.0;
    for (final start in FilmTimes.starts.skip(1)) {
      travel += seg(t, start, start + 900, Curves.easeInOutCubic);
    }
    for (final (i, (art, at, size, turn, depth)) in _air.indexed) {
      final come = seg(t, 200 + i * 60, 700 + i * 60, Curves.easeOutBack);
      final bob = math.sin(t / 1100 + i * 1.7) * 5 * depth;
      if (words > 0 && at.dx > 330 || words < 0 && at.dx < 30) continue;
      final y = (at.dy + 60 - travel * 90 * depth) % 460 - 40;
      // Gone before it reaches the line above or the words below.
      final near = seg(y, -16, 16) * (1 - seg(y, 380, 412));
      if (size * come * near < 9) continue;
      _sprite(
        art,
        Offset(at.dx, y + bob),
        size * come * near,
        angle: turn + travel * .9 * (i.isEven ? 1 : -1) + bob * .012,
      );
    }
  }

  // Chapters -----------------------------------------------------------------

  void _meet(double t) {
    final fall = dropOf(t - 60, 380);
    final squash = squashOf(t, 440, 1.1) + squashOf(t, 1950, .5);
    _canvas
      ..save()
      ..translate(0, -330 * fall);
    _head(headFirst, t, squash, (i) {
      if (i == 2) return null;
      final order = i < 2 ? i : i - 1;
      return 560.0 + order * 105;
    });
    _canvas.restore();
    if (t > 2560) {
      final p = seg(t, 2560, 2860, Curves.easeOutBack);
      _sprite(
        '$_film/spark.webp',
        looseSpark(headFirst),
        36 * p,
        angle: (1 - p) * 2,
      );
    }
    _burst(t, 2620, looseBlock(headFirst), 7, 96);
    _hero(t);
  }

  void _head(
    Rect head,
    double t,
    double squash,
    double? Function(int i) comes,
  ) {
    _canvas
      ..save()
      ..translate(head.center.dx, head.bottom)
      ..scale(1 + squash * .05, 1 - squash * .07)
      ..translate(-head.center.dx, -head.bottom);
    _sprite('$_film/head.webp', head.center, head.width);
    final size = headBlock(head);
    for (var i = 0; i < 9; i++) {
      final at = comes(i);
      if (at == null) continue;
      final p = seg(t, at, at + 430);
      if (p <= 0) continue;
      final to = headCell(head, i);
      final a = i * 2.4 + .6;
      final from = to + Offset(math.cos(a), math.sin(a) - .5) * 300;
      final e = Curves.easeInOut.transform(p);
      final land = squashOf(t, at + 430, 1.1);
      final wave = hopOf(t - FilmTimes.home - 160 - (i % 3 + i ~/ 3) * 70, 14);
      _sprite(
        _blocks[i],
        Offset.lerp(from, to, e)! - Offset(0, 90 * 4 * p * (1 - p) * .5 + wave),
        mix(size * 1.7, size, e),
        angle: (1 - p) * (i.isEven ? 4 : -4),
        squash: land,
      );
    }
    _canvas.restore();
  }

  // The second chapter: three games.

  void _play(double t) {
    final tone = tones[1];
    if (t < FilmTimes.boardOut[0] + 240) _memory(t, tone);
    if (t >= FilmTimes.boardIn[1] && t < FilmTimes.boardOut[1] + 240) {
      _odd(t, tone);
    }
    if (t >= FilmTimes.boardIn[2]) _sum(t, tone);
    _fallingBar(t);
    final inTile = [
      for (var i = 0; i < 3; i++)
        t >= FilmTimes.boardIn[i] && t < FilmTimes.boardOut[i] + 90,
    ].contains(true);
    if (!inTile) _hero(t);
    _dot(t);
    _finger(t);
  }

  /// How open a board is: its pieces grow out of the block and go back.
  double _open(double t, int board, double order) {
    final start = FilmTimes.boardIn[board], end = FilmTimes.boardOut[board];
    return seg(
          t,
          start + order * 45,
          start + 300 + order * 45,
          Curves.easeOutBack,
        ) *
        (1 - seg(t, end, end + 210, Curves.easeInCubic));
  }

  void _tray(Rect rect, double open, PlayTone tone) {
    if (open <= 0) return;
    final r = Rect.fromCenter(
      center: rect.center,
      width: rect.width * open,
      height: rect.height * open,
    );
    _canvas.drawRRect(
      RRect.fromRectAndRadius(r, const Radius.circular(30)),
      Paint()..color = tone.well,
    );
  }

  static const _lit = [1, 4, 6];
  static const _memoryTaps = [5700.0, 5900.0, 6100.0];

  Offset _memoryAt(int i) =>
      const Offset(180, 160) + Offset(i % 3 - 1.0, i ~/ 3 - 1.0) * 88;

  void _memory(double t, PlayTone tone) {
    if (t < FilmTimes.boardIn[0]) return;
    _tray(
      const Rect.fromLTWH(38, 18, 284, 284),
      _open(t, 0, 0).clamp(0, 1),
      tone,
    );
    final face = tone.faces.first;
    for (var i = 0; i < 9; i++) {
      final at = _memoryAt(i);
      final far = (at - const Offset(180, 160)).distance / 88;
      final open = i == 4
          ? 1 - seg(t, FilmTimes.boardOut[0] + 60, FilmTimes.boardOut[0] + 90)
          : _open(t, 0, far * 1.4);
      if (open <= 0) continue;
      final place = _lit.indexOf(i);
      // The marks show, hide, and are found again.
      var look = PieceLook.idle;
      var flip = 1.0, lift = 0.0, squash = 0.0;
      if (place >= 0) {
        final show = i == 4 ? 4180.0 : 4680.0 + place * 60;
        final hide = 5280.0, tap = _memoryTaps[place];
        final on = seg(t, show, show + 200, Curves.easeInOut);
        final off = seg(t, hide, hide + 200, Curves.easeInOut);
        final hit = seg(t, tap + 60, tap + 280, Curves.easeInOut);
        flip = hit > 0
            ? hit
            : off > 0
            ? off
            : on;
        final reached = flip >= .5;
        look = hit > 0
            ? (reached ? PieceLook.right : PieceLook.idle)
            : off > 0
            ? (reached ? PieceLook.idle : PieceLook.lit)
            : (reached ? PieceLook.lit : PieceLook.idle);
        lift = (hit > 0 ? hopOf(t - tap, 24) : math.sin(flip * math.pi) * 9);
        squash = squashOf(t, tap + 360, .9);
      }
      final color = switch (look) {
        PieceLook.lit => PlayTone.lit,
        PieceLook.right => PlayTone.right,
        _ => face,
      };
      _piece(
        Offset.lerp(const Offset(180, 160), at, open.clamp(0, 1.2))!,
        const Size(80, 80),
        color,
        scale: open,
        flip: flip,
        lift: lift,
        squash: squash,
        tone: tone,
        inside: (c) {
          if (look == PieceLook.lit) _shape(c, 3, 19, PlayTone.onFace);
          if (look == PieceLook.right) {
            paintMark(_canvas, c, 42, true, PlayTone.onVerdict);
          }
        },
      );
    }
  }

  static const _oddAt = [
    Offset(108, 88),
    Offset(252, 88),
    Offset(108, 232),
    Offset(252, 232),
  ];

  void _odd(double t, PlayTone tone) {
    final hit = FilmTimes.verdicts[1];
    for (var i = 0; i < 4; i++) {
      final open = _open(t, 1, i * .8);
      if (open <= 0) continue;
      final odd = i == 2;
      final flip = odd ? seg(t, hit + 70, hit + 300, Curves.easeInOut) : 0.0;
      final right = flip >= .5;
      final rest = odd ? 0.0 : seg(t, hit + 40, hit + 200, Curves.easeOut);
      final face = right
          ? PlayTone.right
          : Color.lerp(tone.faces[1], tone.ground, .46 * rest)!;
      final ink = right
          ? PlayTone.onVerdict
          : Color.lerp(PlayTone.onFace, face, .34 * rest)!;
      _piece(
        Offset.lerp(const Offset(180, 160), _oddAt[i], open.clamp(0, 1.2))!,
        const Size(134, 134),
        face,
        scale: open,
        flip: odd ? (flip > 0 ? flip : 1) : 1,
        lift: odd ? hopOf(t - hit, 40) : -6 * rest,
        squash: odd ? squashOf(t, hit + 360, 1.1) : 0,
        tone: tone,
        inside: (c) {
          if (odd) {
            _shape(c, 1, right ? 36 : 42, ink);
            if (right) {
              final p = seg(t, hit + 220, hit + 400, Curves.easeOutBack);
              _seal(c + const Offset(47, -47), 36 * p);
            }
          } else {
            final n = const [1, 2, 0, 3][i];
            final r = const [42.0, 25.0, 0.0, 18.0][i];
            for (var k = 0; k < n; k++) {
              _shape(c + Offset((k - (n - 1) / 2) * r * 2.2, 0), 0, r, ink);
            }
          }
        },
      );
    }
  }

  static const _typed = [9000.0, 9350.0];
  static Offset _key(int digit) => digit == 0
      ? const Offset(180, 290)
      : Offset(92.0 + (digit - 1) % 3 * 88, 161.0 + (digit - 1) ~/ 3 * 43);

  void _sum(double t, PlayTone tone) {
    final open = _open(t, 2, 0);
    if (open <= 0) return;
    final done = FilmTimes.verdicts[2];
    final face = tone.faces[1];
    _piece(
      Offset(180, mix(160, 42, open.clamp(0, 1.1))),
      const Size(250, 74),
      face,
      scale: open,
      tone: tone,
      inside: (c) => _text('8 + 4', c, 40, PlayTone.onFace),
    );
    for (var i = 0; i < 2; i++) {
      final typed = seg(t, _typed[i] + 40, _typed[i] + 220, Curves.easeOutBack);
      final wave = done + i * 90;
      final right = t > wave + 120;
      final at = Offset(151.0 + i * 58, mix(160, 111, open.clamp(0, 1)));
      if (typed <= 0) {
        final r = Rect.fromCenter(
          center: at,
          width: 50 * open,
          height: 50 * open,
        );
        _canvas.drawRRect(
          RRect.fromRectAndRadius(r, const Radius.circular(14)),
          Paint()..color = tone.well,
        );
        continue;
      }
      _piece(
        at,
        const Size(50, 50),
        right ? PlayTone.right : face,
        scale: math.max(.4, typed) * open,
        lift: hopOf(t - wave, 20),
        squash: squashOf(t, _typed[i] + 220, .7) + squashOf(t, wave + 360, .8),
        tone: tone,
        inside: (c) => _text(
          i == 0 ? '1' : '2',
          c,
          28,
          right ? PlayTone.onVerdict : PlayTone.onFace,
        ),
      );
    }
    for (var d = 1; d <= 10; d++) {
      final digit = d % 10;
      final o = _open(t, 2, 1 + (d - 1) ~/ 3 * .9);
      if (o <= 0) continue;
      final press = digit == 1
          ? _typed[0]
          : digit == 2
          ? _typed[1]
          : null;
      final sink = press == null
          ? 0.0
          : math.sin(seg(t, press - 60, press + 120) * math.pi);
      _piece(
        Offset.lerp(const Offset(180, 160), _key(digit), o.clamp(0, 1.1))!,
        const Size(82, 38),
        PlayTone.plain,
        scale: o,
        sink: sink,
        tone: tone,
        inside: (c) => _text('$digit', c, 20, PlayTone.onFace),
      );
    }
  }

  /// The locked row of the shelf, once the shelf itself has gone.
  void _fallingBar(double t) {
    final d = t - FilmTimes.shelfOut;
    if (d < 0 || d > 340) return;
    const rect = Rect.fromLTWH(-66, -22, 132, 44);
    _canvas
      ..save()
      ..translate(180, 358 + d * d * .0004)
      ..scale(1 - seg(d, 60, 340, Curves.easeInBack));
    paintSlab(_canvas, rect, PlayTone.pop, 6, 11.2, tones[1].outline);
    _text('×3', const Offset(0, -3), 20.8, PlayTone.onFace);
    _canvas.restore();
  }

  /// The player's fingertip.
  void _finger(double t) {
    const keys = <(double, Offset)>[
      (5380, Offset(250, 330)),
      (5700, Offset(180, 72)),
      (5900, Offset(180, 160)),
      (6100, Offset(92, 248)),
      (7250, Offset(230, 300)),
      (7600, Offset(108, 232)),
      (8640, Offset(210, 300)),
      (9000, Offset(92, 161)),
      (9350, Offset(180, 161)),
      (9700, Offset(250, 230)),
    ];
    const shown = [(5380.0, 6260.0), (7250.0, 7780.0), (8640.0, 9480.0)];
    var alpha = 0.0;
    for (final (a, b) in shown) {
      if (t > a && t < b + 180) {
        alpha = seg(t, a, a + 160) * (1 - seg(t, b, b + 180));
      }
    }
    if (alpha <= 0) return;
    var at = keys.first.$2;
    var press = 0.0;
    for (var i = 1; i < keys.length; i++) {
      final (from, start) = keys[i - 1];
      final (to, end) = keys[i];
      if (t >= from) {
        at = Offset.lerp(
          start,
          end,
          Curves.easeInOutCubic.transform(seg(t, from + 40, to - 20)),
        )!;
      }
      if (i != 4 && i != 6 && i != 9) {
        press = math.max(press, math.sin(seg(t, to - 90, to + 110) * math.pi));
      }
    }
    at += const Offset(10, 12);
    final r = 19 - 5 * press;
    _canvas
      ..drawCircle(
        at,
        r,
        Paint()..color = PlayTone.onFace.withValues(alpha: .34 * alpha),
      )
      ..drawCircle(
        at,
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = Colors.white.withValues(alpha: .95 * alpha),
      );
  }

  // The wall of games.

  void _choose(double t) {
    final start = FilmTimes.starts[2], end = FilmTimes.starts[3];
    final slide = seg(t, start, end, Curves.easeOutSine) * 60 - 30;
    _canvas
      ..save()
      ..translate(180.0 - 26 * words, 196)
      ..rotate(-.1);
    for (var i = 0; i < _wall.length; i++) {
      final game = _wall[i];
      if (game == null) continue;
      final row = i ~/ 5, column = i % 5;
      if (words > 0 && column == 4 || words < 0 && column == 0) continue;
      final place = Offset((column - 2) * 112.0, (row - 1.0) * 124.0);
      final far = place.distance / 112;
      final come = seg(
        t,
        start + 380 + far * 90,
        start + 860 + far * 90,
        Curves.easeOutBack,
      );
      if (come <= 0) continue;
      final at =
          Offset.lerp(Offset.zero, place, come)! +
          Offset(row.isEven ? slide : -slide, 0);
      // Then a wave turns every card over to another game.
      final turnAt = start + 2050 + (column + row) * 90;
      final turned = seg(t, turnAt, turnAt + 340, Curves.easeInOut);
      _card(
        turned >= .5 ? _wallBack[i]! : game,
        at,
        const Size(98, 108),
        flip: turned > 0 ? turned : 1,
        lift: math.sin(turned * math.pi) * 14,
        squash: squashOf(t, turnAt + 340, .7),
        scale: math.max(.1, come),
        angle: (1 - come) * (i.isEven ? 1.4 : -1.4),
        // The picture swings behind its card.
        swing: Offset((1 - come) * -16 + slide * (row.isEven ? -.1 : .1), 0),
      );
    }
    _canvas.restore();

    final up = seg(t, start + 250, start + 560, Curves.easeOutBack);
    if (up > 0) {
      final land = squashOf(t, start + 500, 1);
      // One skill after another rolls through the block's stand.
      final roll =
          seg(t, start + 700, end - 700, Curves.easeInOutSine) *
          (_skills.length - 1);
      _piece(
        const Offset(180, 224),
        const Size(124, 120),
        PlayTone.plain,
        scale: up,
        squash: land,
        sink: math.max(0, land) * .5,
        tone: tones[2],
        inside: (c) {
          final window = Rect.fromCenter(center: c, width: 100, height: 92);
          _canvas
            ..save()
            ..clipRRect(
              RRect.fromRectAndRadius(window, const Radius.circular(16)),
            );
          final first = roll.floor();
          // Each stops for a moment in the middle.
          final slide = Curves.easeInOutCubic.transform(roll - first);
          for (var k = 0; k < 2 && first + k < _skills.length; k++) {
            _sprite(
              GameThumbnail.skillArt(_skills[first + k]),
              c + Offset(0, (k - slide) * 100),
              100.5,
            );
          }
          _canvas.restore();
        },
      );
    }
    if (t < end) {
      _burst(t, start + 500, const Offset(180, 170), 9, 150);
      _hero(t);
      _dot(t);
    }
  }

  void _card(
    GameDefinition game,
    Offset at,
    Size size, {
    double scale = 1,
    double angle = 0,
    double squash = 0,
    double lift = 0,
    double flip = 1,
    Offset swing = Offset.zero,
    PlayTone? tone,
  }) => _piece(
    at,
    size,
    GameThumbnail.background(game),
    scale: scale,
    angle: angle,
    squash: squash,
    lift: lift,
    flip: flip,
    tone: tone ?? tones[2],
    // The subject stands a little out of its card, as in the library.
    inside: (c) => _sprite(
      _subject(game),
      c + swing - const Offset(0, 8),
      size.width * .98,
    ),
  );

  // The day.

  void _day(double t) {
    final start = FilmTimes.starts[3], end = FilmTimes.starts[4];
    final tone = tones[3];
    for (var i = 0; i < 3; i++) {
      final come = seg(
        t,
        start + 260 + i * 110,
        start + 700 + i * 110,
        Curves.easeOutBack,
      );
      if (come <= 0) continue;
      final hit = FilmTimes.cardHits[i];
      final last = i == 0 ? squashOf(t, 18760, .8) : 0.0;
      // Out of the block, as the boards.
      final at = Offset.lerp(
        const Offset(180, 141),
        Offset(cardX(i), cardY),
        come,
      )!;
      _card(
        filmDay[i],
        at,
        const Size(100, 118),
        scale: come,
        angle: (1 - come) * 1.2 * (i - 1),
        squash: squashOf(t, hit, 1.3) + last,
        tone: tone,
      );
      final p = seg(t, hit + 40, hit + 260, Curves.easeOutBack);
      _seal(at + const Offset(38, -46), 34 * p);
      _burst(t, hit, at - const Offset(0, 50), 4, 58);
    }
    _flame(t, start, tone);
    if (t < end) {
      _hero(t);
      _dot(t);
    }
  }

  void _flame(double t, double start, PlayTone tone) {
    const at = FilmTimes.ignite;
    final come = seg(t, start + 480, start + 900, Curves.easeOutBack);
    if (come <= 0) return;
    final hot = at + 780;
    final lit = t >= at;
    final punch = squashOf(t, at, 1.8) + squashOf(t, hot, 1.5);
    // It breathes for as long as the chapter moves.
    final lick = lit ? math.sin(t / 130) * .035 + math.sin(t / 71) * .02 : 0.0;
    final grown = lit
        ? mix(1.12, 1.3, seg(t, hot, hot + 260, Curves.easeOutBack))
        : .8;
    final size = 124 * come * grown;
    _canvas
      ..save()
      ..translate(flameAt.dx, flameAt.dy + 52)
      ..scale(1 - punch * .1 - lick, 1 + punch * .16 + lick * 1.6)
      ..skew(lick * .9, 0);
    _sprite(
      t >= hot
          ? '$_film/flame-hot.webp'
          : lit
          ? '$_film/flame-warm.webp'
          : '$_film/flame-cold.webp',
      Offset(0, -size * .42),
      size,
    );
    _canvas.restore();
    _burst(t, at, flameAt, 9, 130);
    _burst(t, hot, flameAt, 7, 118);
    // Embers rise beside it.
    if (lit) {
      for (var i = 0; i < 6; i++) {
        final p = ((t - at) / 1500 + i / 6) % 1;
        if (t - at < i / 6 * 1500) continue;
        final side = i.isEven ? 1 : -1;
        _sprite(
          '$_film/spark.webp',
          flameAt +
              Offset(side * (44 + 14 * math.sin(p * 6 + i)), 40 - 130 * p),
          15 * math.sin(p * math.pi),
          angle: p * 2 * side,
        );
      }
    }
    final days = 1 + (seg(t, at + 160, at + 1200) * 6).round();
    final pill = seg(t, at + 60, at + 340, Curves.easeOutBack);
    if (pill <= 0) return;
    final tick = squashOf((t - at - 160) % 174, 0, .5);
    _piece(
      const Offset(183, 186),
      const Size(156, 40),
      PlayTone.pop,
      scale: pill,
      squash: days < 7 && t > at + 160 ? tick : 0,
      tone: tone,
      inside: (c) => _text(
        streak[days - 1],
        c,
        21,
        PlayTone.onFace,
        width: 136,
        direction: rtl ? TextDirection.rtl : TextDirection.ltr,
      ),
    );
  }

  // Steps that grow with the player.

  void _climb(double t) {
    final start = FilmTimes.starts[4], end = FilmTimes.starts[5];
    final tone = tones[4];
    // What waits at the top.
    final flag = seg(t, 24050, 24500, Curves.easeOutBack);
    if (flag > 0) {
      _sprite(
        '$_brand/badges/hard.png',
        const Offset(98, 112),
        136 * flag,
        angle: (1 - flag) * -.6,
        squash: squashOf(t, 24500, .8),
      );
      _burst(t, 24180, const Offset(98, 112), 9, 130);
    }
    for (var i = 0; i < 4; i++) {
      final come = seg(
        t,
        start + 220 + i * 130,
        start + 640 + i * 130,
        Curves.easeOutBack,
      );
      if (come <= 0) continue;
      final top = stepTop(i), hit = FilmTimes.stepHits[i];
      final size = Size(80, 396 - top);
      final done = seg(t, hit + 40, hit + 420);
      _piece(
        Offset(stepX(i), top + size.height / 2 + (1 - come) * 90),
        size,
        tone.faces[i % 2],
        scale: come.clamp(.05, 1.1),
        squash: squashOf(t, hit, .35),
        tone: tone,
        // The same board, larger on every step.
        inside: (c) {
          final n = i + 1;
          final cell = 58 / n;
          for (var k = 0; k < n * n; k++) {
            final at = Offset(
              size.width / 2 + (k % n - (n - 1) / 2) * cell,
              40 + (k ~/ n - (n - 1) / 2) * cell,
            );
            final marked = (k * 7 + i * 3) % 5 < 2 || n == 1;
            final on = marked && done * n * n > k;
            _canvas.drawRRect(
              RRect.fromRectAndRadius(
                Rect.fromCenter(
                  center: at,
                  width: cell - (n > 2 ? 3 : 5),
                  height: cell - (n > 2 ? 3 : 5),
                ),
                Radius.circular(cell * .22),
              ),
              Paint()
                ..color = on
                    ? PlayTone.right
                    : PlayTone.onFace.withValues(alpha: .2),
            );
            if (on && n < 3) {
              paintMark(_canvas, at, cell * .52, true, PlayTone.onVerdict);
            }
          }
        },
      );
      _burst(t, hit, Offset(stepX(i), top - 6), 5, 62);
    }
    if (t < end) {
      _hero(t);
      _dot(t);
    }
  }

  // Two players and every other way to play.

  void _ways(double t) {
    final start = FilmTimes.starts[5], end = FilmTimes.starts[6];
    final tone = tones[5];
    final passes = FilmTimes.passes;
    for (var i = 0; i < 2; i++) {
      final come = seg(
        t,
        start + 240 + i * 120,
        start + 640 + i * 120,
        Curves.easeOutBack,
      );
      if (come <= 0) continue;
      final hits = [passes[i], passes[i + 2]];
      final color = i == 0 ? const Color(0xffffab5c) : const Color(0xff9ad8ff);
      final shake = hits.fold(0.0, (a, hit) => a + squashOf(t, hit, 1.1));
      _piece(
        playerAt[i],
        const Size(92, 86),
        color,
        scale: come,
        squash: shake,
        tone: tone,
        inside: (c) => _shape(c, i == 0 ? 1 : 3, 24, PlayTone.onFace),
      );
      // Every catch is a point.
      final points = hits.where((hit) => t >= hit).length;
      final last = points == 0 ? 0.0 : hits[points - 1];
      final flip = points == 0 ? 1.0 : seg(t, last + 20, last + 260);
      _piece(
        playerAt[i] + const Offset(0, 74),
        const Size(58, 44),
        PlayTone.plain,
        scale: come,
        flip: flip,
        lift: points == 0 ? 0 : math.sin(flip * math.pi) * 8,
        tone: tone,
        inside: (c) =>
            _text('${flip < .5 ? points - 1 : points}', c, 27, PlayTone.onFace),
      );
      for (final hit in hits) {
        _burst(t, hit, playerAt[i] - const Offset(0, 48), 6, 74);
      }
    }
    // The board between them turns from one way to the next.
    double turnsAt(int i) => i == 0 ? start + 420 : 26200.0 + i * 640;
    final shown = _modes.indexed.lastWhere(
      (m) => t >= turnsAt(m.$1),
      orElse: () => (-1, _modes.first),
    );
    if (shown.$1 >= 0) {
      final at = turnsAt(shown.$1);
      final flip = shown.$1 == 0 ? 1.0 : seg(t, at, at + 320, Curves.easeInOut);
      final face = flip < .5 ? _modes[shown.$1 - 1] : shown.$2;
      _piece(
        boardAt,
        const Size(118, 122),
        face.$2,
        scale: seg(t, start + 420, start + 820, Curves.easeOutBack),
        flip: flip,
        lift: math.sin(flip * math.pi) * 10,
        squash: squashOf(t, FilmTimes.choice, 1.2),
        tone: tone,
        inside: (c) => _icon(face.$1, c, 68, PlayTone.onFace),
      );
    }
    for (var i = 0; i < _modes.length; i++) {
      final at = turnsAt(i) + 160;
      final come = seg(t, at, at + 380, Curves.easeOutBack);
      if (come <= 0) continue;
      _piece(
        Offset(180 + (i - 2) * 64.0, 352),
        const Size(54, 54),
        _modes[i].$2,
        scale: come,
        lift: hopOf(t - FilmTimes.choice - 120 - i * 80, 16),
        tone: tone,
        inside: (c) => _icon(_modes[i].$1, c, 30, PlayTone.onFace),
      );
    }
    _burst(t, FilmTimes.choice, boardAt - const Offset(0, 60), 9, 130);
    if (t < end) {
      _hero(t);
      _dot(t);
    }
  }

  // Bars of the score, climbed.

  void _score(double t) {
    final start = FilmTimes.starts[6], end = FilmTimes.starts[7];
    final tone = tones[6];
    for (var i = 0; i < barTall.length; i++) {
      final come = seg(
        t,
        start + 200 + i * 90,
        start + 660 + i * 90,
        Curves.easeOutBack,
      );
      if (come <= 0) continue;
      final step = barSteps.indexOf(i);
      final hit = step < 0 ? 1e9 : FilmTimes.barHits[step];
      final size = Size(46, math.max(20, barTall[i] * come));
      _piece(
        Offset(barX(i), barFoot - size.height / 2),
        size,
        t >= hit ? PlayTone.pop : tone.faces[1],
        squash: squashOf(t, hit, .4),
        tone: tone,
      );
      if (step >= 0) {
        _burst(t, hit, Offset(barX(i), barFoot - barTall[i]), 4, 54);
      }
    }
    // The score counts up with every hop.
    final up = seg(t, start + 480, start + 860, Curves.easeOutBack);
    if (up > 0) {
      var score = 0.0;
      for (final hit in FilmTimes.barHits) {
        score += 160 * seg(t, hit, hit + 380, Curves.easeOutCubic);
      }
      _piece(
        const Offset(100, 92),
        const Size(150, 86),
        PlayTone.plain,
        scale: up,
        squash: FilmTimes.barHits.fold(
          0.0,
          (a, hit) => a + squashOf(t, hit + 60, .5),
        ),
        tone: tone,
        inside: (c) => _text('${score.round()}', c, 50, PlayTone.onFace),
      );
      final star = seg(t, 32900, 33300, Curves.easeOutBack);
      if (star > 0) {
        _sprite(
          '$_film/star.webp',
          const Offset(172, 54),
          46 * star,
          angle: (1 - star) * 3 + .15,
        );
        _burst(t, 32950, const Offset(172, 54), 6, 80);
      }
    }
    if (t < end) {
      _hero(t);
      _dot(t);
    }
  }

  // The garden wakes up under the block.

  void _plots(double t) {
    final start = FilmTimes.starts[7], end = FilmTimes.starts[8];
    final tone = tones[7];
    final hits = FilmTimes.plotHits;
    final open = seg(t, start + 200, start + 620, Curves.easeOutBack);
    if (open > 0) {
      final bed = Rect.fromCenter(
        center: const Offset(180, 244),
        width: 320 * open,
        height: 244 * open,
      );
      _canvas.drawRRect(
        RRect.fromRectAndRadius(bed, const Radius.circular(28)),
        Paint()
          ..color = tone.dark
              ? const Color(0xff25392d)
              : const Color(0xffa9cf8f),
      );
    }
    for (var i = 0; i < 12; i++) {
      final column = i % 4, row = i ~/ 4;
      final come = seg(
        t,
        start + 320 + (column + row) * 60,
        start + 700 + (column + row) * 60,
        Curves.easeOutBack,
      );
      if (come <= 0) continue;
      final press = plotPath.indexOf((column, row));
      final squash = press < 0 ? 0.0 : squashOf(t, hits[press], 1);
      final light = (column + row).isEven;
      _canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: plotAt(column, row) + Offset(0, squash * 3),
            width: (plotSize - 4) * come,
            height: (plotSize - 4) * come,
          ),
          const Radius.circular(16),
        ),
        Paint()
          ..color = tone.dark
              ? (light ? const Color(0xff3f5a44) : const Color(0xff36503c))
              : (light ? const Color(0xffe5eed6) : const Color(0xffd3e4bf)),
      );
    }
    for (final (i, (at, size, name, from)) in _plants.indexed) {
      // Up as the block leaves; the last ones after its last landing.
      final when = from < 4 ? hits[from] + 200 : hits[4] + 180 + (i - 4) * 170;
      final grown = seg(t, when, when + 460, Curves.easeOutBack);
      if (grown <= 0) continue;
      final middle = Offset(66 + at.dx * 76, 168 + at.dy * 76);
      final image = images['$_garden/$name.webp'];
      final tall = image == null ? size : size * image.height / image.width;
      final sway =
          math.sin(t / 420 + i * 1.9) * .025 * seg(t, when, when + 900);
      _canvas
        ..save()
        // It stands on its plot and grows from there.
        ..translate(middle.dx, middle.dy + tall / 2)
        ..rotate(name == 'fern' || name == 'flowers' ? sway : 0)
        ..scale(.5 + .5 * grown, grown);
      _sprite('$_garden/$name.webp', Offset(0, -tall / 2), size);
      _canvas.restore();
      _burst(t, when + 60, middle, 5, 62);
    }
    if (t < end) {
      _hero(t);
      _dot(t);
    }
  }

  // Home again.

  void _grow(double t) {
    final start = FilmTimes.starts[8];
    final rise = seg(t, start + 240, start + 760, Curves.easeOutBack);
    if (rise > 0) {
      _canvas
        ..save()
        ..translate(headLast.center.dx, headLast.center.dy)
        ..scale(rise)
        ..translate(-headLast.center.dx, -headLast.center.dy);
      _head(
        headLast,
        t,
        squashOf(t, FilmTimes.home, 1.5) + squashOf(t, start + 700, .6),
        (i) => i == 2 ? null : 0,
      );
      _canvas.restore();
    }
    for (var i = 0; i < 5; i++) {
      final hit = FilmTimes.medalHits[i];
      final come = seg(
        t,
        start + 420 + i * 90,
        start + 760 + i * 90,
        Curves.easeOutBack,
      );
      if (come <= 0) continue;
      final won = seg(t, hit, hit + 560, Curves.easeOut);
      final cheer = hopOf(t - FilmTimes.home - 260 - i * 80, 16);
      final squash = squashOf(t, hit, 1.2);
      final at = medalAt(i) - Offset(0, cheer);
      _canvas
        ..save()
        ..translate(at.dx, at.dy)
        ..scale(
          // One turn round its own axis when the block lands on it.
          (won > 0 && won < 1 ? math.cos(won * math.pi * 2) : 1) *
              (1 + squash * .1),
          1 - squash * .12,
        );
      _sprite(_levels[i], Offset.zero, medalSize * come * mix(.78, 1.08, won));
      _canvas.restore();
      _burst(t, hit, at, 3, 46);
    }
    _burst(t, FilmTimes.home, headLast.center - const Offset(0, 40), 16, 230);
    _hero(t);
    _dot(t);
  }

  // The two characters -------------------------------------------------------

  void _hero(double t) {
    final pose = blockAt(t);
    var at = pose.at;
    if (t > FilmTimes.home) {
      // In its place it moves with the head and joins the wave.
      final squash = squashOf(t, FilmTimes.home, 1.5);
      at = Offset(
        headLast.center.dx + (at.dx - headLast.center.dx) * (1 + squash * .05),
        headLast.bottom + (at.dy - headLast.bottom) * (1 - squash * .07),
      );
      at -= Offset(0, hopOf(t - FilmTimes.home - 300, 14));
    }
    _sprite(
      '$_film/block-orange.webp',
      at,
      pose.size,
      angle: pose.angle,
      squash: pose.squash,
    );
  }

  /// Dot jumps from the shelf onto the block, rides it, and gets off to
  /// watch the end.
  void _dot(double t) {
    const on = FilmTimes.shelfOut;
    if (t < on) return;
    Offset seat(double at) {
      final b = blockAt(at);
      return b.at - Offset(0, b.size * .44 * (1 - b.squash * .13));
    }

    // It follows a little late, and leaves its seat when the block lands.
    var feet = seat(t - 34);
    final now = seat(t);
    if (feet.dy > now.dy) feet = Offset(feet.dx, now.dy);
    var size = 45.0;
    var squash = 0.0;
    final jump = seg(t, on, 11300);
    if (jump < 1) {
      feet =
          Offset.lerp(
            const Offset(180, 338),
            now,
            Curves.easeInOut.transform(jump),
          )! -
          Offset(0, 60 * 4 * jump * (1 - jump));
    } else {
      squash = squashOf(t, 11300, 1);
    }
    for (final hit in [
      11800.0,
      ...FilmTimes.cardHits,
      18760.0,
      ...FilmTimes.stepHits,
      ...FilmTimes.passes,
      FilmTimes.choice,
      ...FilmTimes.barHits,
      ...FilmTimes.plotHits,
      ...FilmTimes.medalHits.take(4),
    ]) {
      feet -= Offset(0, hopOf(t - hit + 20, 13));
      squash += squashOf(t, hit + 330, .7);
    }
    const off = FilmTimes.off, floor = Offset(296, 392);
    final down = seg(t, off, off + 520);
    if (down > 0) {
      feet =
          Offset.lerp(seat(off), floor, down)! -
          Offset(0, 70 * 4 * down * (1 - down));
      size = mix(45, 58, down);
      squash = squashOf(t, off + 520, 1.1);
      for (final k in [0, 1]) {
        feet -= Offset(0, hopOf(t - FilmTimes.home - 200 - k * 420, 34));
        squash += squashOf(t, FilmTimes.home + 560 + k * 420, .9);
      }
    }
    _canvas
      ..save()
      ..translate(feet.dx, feet.dy);
    paintDot(
      _canvas,
      size,
      mood: DotMood.happy,
      squash: squash,
      // Indigo on indigo: at the end it stands out like a sticker.
      outline: t >= FilmTimes.starts[8] ? Colors.white : null,
      tilt: jump >= 1 && down <= 0
          ? ((now.dx - feet.dx) * .02).clamp(-.35, .35)
          : 0,
    );
    _canvas.restore();
  }

  // Pieces -------------------------------------------------------------------

  /// Stars and sparks thrown out of [from].
  void _burst(double t, double at, Offset from, int n, double reach) {
    final d = t - at;
    if (d <= 0 || d >= 900) return;
    final p = d / 900;
    for (var i = 0; i < n; i++) {
      final a =
          -math.pi / 2 + (i - (n - 1) / 2) * (math.pi * 1.7 / n) + i % 2 * .16;
      final far =
          reach *
          (.72 + i % 3 * .16) *
          (.3 + .7 * Curves.easeOutCubic.transform(p));
      final size = (reach * .06 + 13) * math.sin(math.pi * math.sqrt(p));
      // Smaller than this only the outline is left.
      if (size < 8) continue;
      _sprite(
        i % 3 == 1 ? '$_film/star.webp' : '$_film/spark.webp',
        from + Offset(math.cos(a), math.sin(a)) * far + Offset(0, 60 * p * p),
        size,
        angle: p * (i.isEven ? 3 : -3),
      );
    }
  }

  void _seal(Offset at, double size) {
    if (size <= 1) return;
    _canvas
      ..drawCircle(at, size / 2 + 3, Paint()..color = Colors.white)
      ..drawCircle(at, size / 2, Paint()..color = PlayTone.right);
    paintMark(_canvas, at, size * .58, true, PlayTone.onVerdict);
  }

  /// A thick piece of the games. [inside] draws round the middle it is given.
  void _piece(
    Offset at,
    Size size,
    Color face, {
    double scale = 1,
    double flip = 1,
    double lift = 0,
    double squash = 0,
    double angle = 0,
    double sink = 0,
    PlayTone? tone,
    void Function(Offset middle)? inside,
  }) {
    if (scale <= 0) return;
    final big = size.shortestSide;
    final depth = (big * .1).clamp(4.0, 12.0);
    // Edge on halfway through a turn.
    final turned = flip >= 1 || flip <= 0 ? 1.0 : (2 * flip - 1).abs();
    _canvas
      ..save()
      ..translate(at.dx, at.dy + size.height / 2 * scale - lift)
      ..rotate(angle)
      ..scale(
        scale * math.max(.03, turned) * (1 + squash * .1),
        scale * (1 - squash * .13),
      )
      ..translate(-size.width / 2, -size.height);
    SlabPainter(
      face: face,
      depth: depth,
      sink: sink,
      radius: (big * .2).clamp(9.0, 26.0),
      outline: tone?.outline,
    ).paint(_canvas, size);
    inside?.call(
      Offset(size.width / 2, (size.height - depth) / 2 + depth * sink),
    );
    _canvas.restore();
  }

  /// The games' own marks: 0 circle, 1 triangle, 3 diamond.
  void _shape(Offset c, int kind, double r, Color color) {
    final paint = Paint()..color = color;
    if (kind == 0) {
      _canvas.drawCircle(c, r, paint);
      return;
    }
    final points = kind == 1
        ? [Offset(0, -r * .86), Offset(r, r * .78), Offset(-r, r * .78)]
        : [
            Offset(0, -r),
            Offset(r * .72, 0),
            Offset(0, r),
            Offset(-r * .72, 0),
          ];
    _canvas.drawPath(
      Path()..addPolygon([for (final p in points) c + p], true),
      paint,
    );
  }

  void _text(
    String text,
    Offset c,
    double size,
    Color color, {
    double? width,
    TextDirection direction = TextDirection.ltr,
  }) {
    final painter = _texts[(text, size, color)] ??= TextPainter(
      text: TextSpan(
        text: text,
        style: figure.copyWith(fontSize: size, color: color),
      ),
      textDirection: direction,
      maxLines: 1,
    )..layout();
    final fit = width == null ? 1.0 : math.min(1.0, width / painter.width);
    _canvas
      ..save()
      ..translate(c.dx, c.dy)
      ..scale(fit);
    painter.paint(_canvas, Offset(-painter.width / 2, -painter.height / 2));
    _canvas.restore();
  }

  /// One of the app's own flat marks.
  void _icon(IconData icon, Offset c, double size, Color color) {
    final glyph = String.fromCharCode(icon.codePoint);
    final painter = _texts[(glyph, size, color)] ??= TextPainter(
      text: TextSpan(
        text: glyph,
        style: TextStyle(
          fontFamily: icon.fontFamily,
          package: icon.fontPackage,
          fontSize: size,
          height: 1,
          color: color,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    painter.paint(_canvas, c - Offset(painter.width / 2, painter.height / 2));
  }

  void _sprite(
    String art,
    Offset at,
    double width, {
    double angle = 0,
    double squash = 0,
  }) {
    final image = images[art];
    if (image == null || width <= 0) return;
    final height = width * image.height / image.width;
    _canvas
      ..save()
      ..translate(at.dx, at.dy + (squash == 0 ? 0 : height / 2 * squash * .13))
      ..rotate(angle)
      ..scale(1 + squash * .1, 1 - squash * .13)
      ..drawImageRect(
        image,
        Offset.zero & Size(image.width.toDouble(), image.height.toDouble()),
        Rect.fromCenter(center: Offset.zero, width: width, height: height),
        Paint()..filterQuality = FilterQuality.medium,
      )
      ..restore();
  }

  @override
  bool shouldRepaint(FilmPainter old) =>
      old.images != images ||
      old.tones != tones ||
      old.figure != figure ||
      old.rtl != rtl ||
      old.words != words;
}
