import 'dart:math' as math;

import 'package:flutter/animation.dart';

import '../../games/framework/play/play_motion.dart';

/// The clock of the welcome film in milliseconds, and where its hero, the
/// orange block of the app icon, is at any moment.
abstract final class FilmTimes {
  static const double total = 44400;

  /// When each chapter begins.
  static const starts = <double>[
    0, // meet
    3600, // three games
    11300, // choose
    15800, // the day
    21300, // climb
    25700, // ways to play
    30500, // how it goes
    34900, // garden
    39500, // home
  ];

  /// A finished picture of each chapter, for reduced motion.
  static const stills = <double>[
    3400,
    10700,
    15500,
    21000,
    25500,
    30300,
    34700,
    39300,
    total,
  ];

  static int get chapters => starts.length;

  static int chapterAt(double t) => starts.lastIndexWhere((s) => t >= s);

  static double endOf(int chapter) =>
      chapter + 1 < chapters ? starts[chapter + 1] - 1 : total;

  // The three games of the second chapter --------------------------------

  /// Boards unfold from the block at [boardIn] and fold back at [boardOut].
  static const boardIn = <double>[4150, 6900, 8300];
  static const boardOut = <double>[6620, 8000, 10750];

  /// The right answers.
  static const verdicts = <double>[6100, 7600, 9600];

  /// The shelf gives way to a falling bar and Dot jumps on the block.
  static const double shelfOut = 10750;

  // The day ----------------------------------------------------------------

  static const cardHits = <double>[16800, 17400, 18000];
  static const double ignite = 18450;

  // The steps, the ways to play, the bars and the garden ---------------------

  static const stepHits = <double>[22000, 22650, 23300, 23950];
  static const passes = <double>[26500, 27150, 27800, 28450];
  static const double choice = 29200;
  static const barHits = <double>[31300, 31800, 32300, 32800];
  static const plotHits = <double>[35600, 36200, 36800, 37400, 38050];

  // The end ----------------------------------------------------------------

  static const medalHits = <double>[40550, 40870, 41190, 41510, 41830];

  /// Dot gets off the block.
  static const double off = 41900;
  static const double home = 42500;
}

/// The film's stage. The picture is laid out in these units and scaled.
const filmSize = Size(360, 400);

/// The square the head is drawn in at the start and at the end.
const headFirst = Rect.fromLTWH(30, 46, 300, 300);
const headLast = Rect.fromLTWH(65, 144, 230, 230);

/// The middle of place [i] in the head drawn in [head]. The picture is the
/// 664 units round the middle of the 1024 of the logo.
Offset headCell(Rect head, int i) =>
    head.center +
    Offset(360.0 + i % 3 * 116 - 512, 358.0 + i ~/ 3 * 116 - 512) *
        (head.width / 664);

double headBlock(Rect head) => 110 * head.width / 664;

/// Where the loose block and its spark sit in the logo.
Offset looseBlock(Rect head) =>
    head.center + const Offset(147, -210) * (head.width / 664);
Offset looseSpark(Rect head) =>
    head.center + const Offset(234, -276) * (head.width / 664);

/// Steps of the climb: the top of step [i] and its middle.
double stepX(int i) => 51.0 + 86 * i;
double stepTop(int i) => 318.0 - 58 * i;

/// The two players between whom the block flies, and the mode board.
const playerAt = [Offset(60, 214), Offset(300, 214)];
const boardAt = Offset(180, 206);

/// Bars of the score; the block uses some of them as stairs.
const barTall = <double>[62, 104, 84, 146, 126, 206];
const barSteps = [0, 1, 3, 5];
double barX(int i) => 45.0 + 54 * i;
const barFoot = 378.0;

/// Plots of the garden.
const plotSize = 74.0;
Offset plotAt(int column, int row) =>
    Offset(66.0 + column * 76, 168.0 + row * 76);
const plotPath = [(0, 0), (1, 1), (2, 0), (3, 1), (2, 2)];

const cardY = 290.0;
double cardX(int i) => 66.0 + 114 * i;
const flameAt = Offset(180, 92);

/// Medals round the head.
Offset medalAt(int i) {
  final a = const [-166.0, -128.0, -90.0, -52.0, -14.0][i] / 180 * math.pi;
  return const Offset(180, 258) + Offset(math.cos(a), math.sin(a)) * 150;
}

const medalSize = 62.0;

/// One leap of the block, from wherever it was.
class _Leap {
  const _Leap(
    this.from,
    this.to,
    this.at,
    this.size, {
    this.arc = 60,
    this.turns = 0,
    this.angle = 0,
    this.squash = 1,
  });

  final double from, to;
  final Offset at;
  final double size, arc, turns, angle, squash;
}

typedef BlockPose = ({Offset at, double size, double angle, double squash});

const _centre = Offset(180, 160);

final _leaps = <_Leap>[
  _Leap(1450, 1950, headCell(headFirst, 2), 50, arc: 90, turns: 1),
  _Leap(
    2250,
    2620,
    looseBlock(headFirst),
    50,
    arc: 34,
    angle: 10 / 180 * math.pi,
    squash: .7,
  ),
  const _Leap(3640, 4150, _centre, 84, arc: 90, turns: 1),
  // Between the boards it bounces on the spot.
  const _Leap(6640, 6920, _centre, 84, arc: 44, turns: .5, squash: .6),
  const _Leap(8040, 8320, _centre, 84, arc: 44, turns: .5, squash: .6),
  // Up on the plate with the number of games.
  const _Leap(11340, 11800, Offset(180, 141), 60, arc: 84, turns: 1),
  for (final (i, hit) in FilmTimes.cardHits.indexed)
    _Leap(
      hit - (i == 0 ? 520 : 440),
      hit,
      Offset(cardX(i), cardY - 59 - 24),
      52,
      arc: i == 0 ? 70 : 62,
      turns: i == 0 ? 0 : .25,
    ),
  // Through the flame, back to the first card.
  _Leap(
    18160,
    18760,
    Offset(cardX(0), cardY - 59 - 24),
    52,
    arc: 116,
    turns: -1,
  ),
  for (final (i, hit) in FilmTimes.stepHits.indexed)
    _Leap(
      hit - (i == 0 ? 640 : 460),
      hit,
      Offset(stepX(i), stepTop(i) - 22),
      46,
      arc: i == 0 ? 80 : 46,
      turns: i == 0 ? 0 : .25,
      squash: 1.1,
    ),
  // There and back between the players.
  for (final (i, hit) in FilmTimes.passes.indexed)
    _Leap(
      hit - (i == 0 ? 740 : 560),
      hit,
      playerAt[i % 2] - const Offset(0, 66),
      46,
      arc: i == 0 ? 60 : 84,
      turns: i.isEven ? -.5 : .5,
      squash: 1.2,
    ),
  _Leap(
    28680,
    FilmTimes.choice,
    boardAt - const Offset(0, 86),
    50,
    arc: 70,
    turns: -.5,
    squash: 1.2,
  ),
  for (final (i, hit) in FilmTimes.barHits.indexed)
    _Leap(
      hit - (i == 0 ? 720 : 400),
      hit,
      Offset(barX(barSteps[i]), barFoot - barTall[barSteps[i]] - 21),
      44,
      arc: i == 0 ? 70 : 40,
      turns: i == 0 ? 0 : .25,
    ),
  for (final (i, hit) in FilmTimes.plotHits.indexed)
    _Leap(
      hit - (i == 0 ? 640 : 480),
      hit,
      plotAt(plotPath[i].$1, plotPath[i].$2) - const Offset(0, 12),
      44,
      arc: i == 0 ? 60 : 58,
      turns: i == 0 ? 0 : .25,
      squash: 1.2,
    ),
  for (final (i, hit) in FilmTimes.medalHits.indexed)
    _Leap(
      hit - (i == 0 ? 560 : 290),
      hit,
      medalAt(i) - const Offset(0, medalSize / 2 + 15),
      36,
      arc: i == 0 ? 60 : 30,
      turns: .25,
      squash: .7,
    ),
  _Leap(
    41960,
    FilmTimes.home,
    headCell(headLast, 2),
    110 * 230 / 664,
    arc: 70,
    turns: -1,
    squash: 1.2,
  ),
];

/// The hero at [t].
BlockPose blockAt(double t) {
  var at = const Offset(420, -70);
  var size = 90.0, angle = 0.0;
  for (final (i, leap) in _leaps.indexed) {
    if (t < leap.from) {
      // It crouches before it leaves.
      final dip = i == 0 ? 0.0 : seg(t, leap.from - 130, leap.from);
      final last = i == 0 ? null : _leaps[i - 1];
      return (
        at: at,
        size: size,
        angle: angle,
        squash:
            math.sin(dip * math.pi) * .8 +
            (last == null ? 0 : squashOf(t, last.to, last.squash)),
      );
    }
    final end = angle + leap.turns * math.pi * 2;
    if (t < leap.to) {
      final p = seg(t, leap.from, leap.to);
      final e = Curves.easeInOut.transform(p);
      return (
        at:
            Offset.lerp(at, leap.at, mix(p, e, .5))! -
            Offset(0, leap.arc * 4 * p * (1 - p)),
        size: mix(size, leap.size, e),
        angle: mix(angle, end + leap.angle, Curves.easeOut.transform(p)),
        // Long at speed, round at the top.
        squash: -.55 * math.pow(2 * p - 1, 2) * math.min(1, 6 * p),
      );
    }
    at = leap.at;
    size = leap.size;
    // Whole turns fall away; quarter turns look the same on a square.
    angle = leap.angle;
  }
  return (
    at: at,
    size: size,
    angle: angle,
    squash: squashOf(t, _leaps.last.to, _leaps.last.squash),
  );
}
