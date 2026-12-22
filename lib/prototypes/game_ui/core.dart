/// Shared logic for the in-game look-and-feel prototypes (branch
/// game-ui-options). Not wired into the app: open it with
/// `flutter run -t lib/prototypes/game_ui/main.dart`.
///
/// The three options share these rules, data and timelines, so what differs
/// between them is only shape, ground, colour, feedback and motion.
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

enum ProtoGame { odd, grid, word }

extension ProtoGameText on ProtoGame {
  String get title => switch (this) {
    ProtoGame.odd => 'Tìm ô khác biệt',
    ProtoGame.grid => 'Ô nhớ vị trí',
    ProtoGame.word => 'Ghép từ',
  };

  String get unit => switch (this) {
    ProtoGame.odd => 'ô đúng',
    ProtoGame.grid => 'bàn đúng',
    ProtoGame.word => 'từ đúng',
  };
}

/// One play session: marks, streak and the countdown.
class Session extends ChangeNotifier {
  Session({
    required this.total,
    List<bool> history = const [],
    double timeLeftMs = 30000,
    this.timeTotalMs = 30000,
  }) : time = ValueNotifier(timeLeftMs) {
    for (final right in history) {
      _add(right);
    }
    markSerial = 0;
  }

  final int total;
  final double timeTotalMs;
  final ValueNotifier<double> time;
  final marks = <bool>[];

  /// How long each answer took, for the result.
  final paces = <double>[];
  int streak = 0;
  int best = 0;
  int markSerial = 0;
  double _pace = 1500;
  bool frozen = false;

  int get right => marks.where((m) => m).length;
  bool get low => time.value <= 5000;
  bool get done => marks.length >= total || time.value <= 0;
  double get averageSeconds =>
      paces.isEmpty ? 0 : paces.reduce((a, b) => a + b) / paces.length / 1000;

  void tick(double ms) {
    if (frozen || done) return;
    _pace += ms;
    time.value = math.max(0, time.value - ms);
  }

  void _add(bool right) {
    marks.add(right);
    paces.add(_pace.clamp(600, 4000));
    // Uneven sample paces for the seeded history only.
    _pace = 900 + (marks.length * 710) % 1300;
    streak = right ? streak + 1 : 0;
    best = math.max(best, streak);
  }

  void answer(bool right) {
    _add(right);
    _pace = 0;
    markSerial++;
    notifyListeners();
  }

  @override
  void dispose() {
    time.dispose();
    super.dispose();
  }
}

/// A session part-way through, so every state is reached within seconds.
Session sampleSession(ProtoGame game) => switch (game) {
  ProtoGame.odd => Session(
    total: 8,
    history: [true, false, true, true],
    timeLeftMs: 9000,
  ),
  ProtoGame.grid => Session(
    total: 6,
    history: [false, true, true],
    timeLeftMs: 8600,
  ),
  ProtoGame.word => Session(
    total: 6,
    history: [false, true, true],
    timeLeftMs: 9300,
  ),
};

/// Eases [t] (ms) between [a] and [b].
double seg(double t, double a, double b, [Curve c = Curves.linear]) =>
    c.transform(((t - a) / (b - a)).clamp(0.0, 1.0));

/// A damped spring from 0 to 1, [t] in ms.
double springTo(double t, {double period = 260, double damping = 6}) {
  if (t <= 0) return 0;
  final x = t / 1000;
  return 1 -
      math.exp(-damping * 2 * x) * math.cos(2 * math.pi * t / (period * 1.35));
}

/// Drives one board: entering, playing, showing a verdict, moving on.
abstract class FlowState<T extends StatefulWidget> extends State<T>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  double now = 0;
  double _activeUntil = 1200;
  int round = 0;
  bool? verdict;
  double answerAt = -1e9;
  double enterAt = 0;

  Session get session;
  VoidCallback get onDone;

  /// How long a verdict stays before the next board; a tap skips it.
  double get holdRight;
  double get holdWrong;
  double get enterMs;

  /// From here on a new board is visible enough to be answered.
  double get settleMs => enterMs * .4;

  /// Keeps what the leaving board needs, then resets for the next one.
  void onAdvance();

  void onFrame() {}

  bool get still => MediaQuery.disableAnimationsOf(context);

  /// Ms since [mark]; "long ago" when motion is off, so every timeline is
  /// drawn in its final state at once.
  double since(double mark) => still ? 1e6 : now - mark;

  double get sinceAnswer => verdict == null ? -1 : since(answerAt);
  double get sinceEnter => since(enterAt);

  /// The streak moment's clock. With motion off it appears whole, after the
  /// verdict itself has had time to be read.
  double get sinceCombo => verdict == null
      ? -1
      : still
      ? (now - answerAt > 450 ? 900 : -1)
      : sinceAnswer;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_tick)..start();
  }

  void keepAlive(double ms) => _activeUntil = math.max(_activeUntil, now + ms);

  void _tick(Duration elapsed) {
    final next = elapsed.inMicroseconds / 1000;
    final dt = next - now;
    now = next;
    session.tick(dt);
    onFrame();
    if (verdict == null) {
      if (session.time.value <= 0) {
        _ticker.stop();
        onDone();
        return;
      }
    } else if (now - answerAt >= (verdict! ? holdRight : holdWrong)) {
      advance();
      if (!mounted) return;
    }
    if (now < _activeUntil) setState(() {});
  }

  void judge(bool right) {
    HapticFeedback.lightImpact();
    if (!right) HapticFeedback.mediumImpact();
    setState(() {
      verdict = right;
      answerAt = now;
      session.answer(right);
      keepAlive((right ? holdRight : holdWrong) + enterMs + 600);
    });
  }

  void advance() {
    if (session.done) {
      _ticker.stop();
      onDone();
      return;
    }
    setState(() {
      onAdvance();
      round++;
      verdict = null;
      enterAt = now;
      keepAlive(enterMs + 700);
    });
  }

  /// A tap while a verdict shows goes straight on; it never waits.
  bool skipVerdict() {
    if (verdict == null) return false;
    if (now - answerAt > 140) advance();
    return true;
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }
}

// Find the odd tile ---------------------------------------------------------

enum Glyph { circle, triangle, square, diamond }

typedef OddTile = ({Glyph shape, int count, bool solid});
typedef OddBoard = ({List<OddTile> tiles, int odd});

const oddBoards = <OddBoard>[
  (
    tiles: [
      (shape: Glyph.circle, count: 1, solid: true),
      (shape: Glyph.circle, count: 3, solid: true),
      (shape: Glyph.triangle, count: 2, solid: true),
      (shape: Glyph.circle, count: 2, solid: true),
    ],
    odd: 2,
  ),
  (
    tiles: [
      (shape: Glyph.square, count: 2, solid: true),
      (shape: Glyph.circle, count: 3, solid: true),
      (shape: Glyph.triangle, count: 2, solid: true),
      (shape: Glyph.diamond, count: 2, solid: true),
    ],
    odd: 1,
  ),
  (
    tiles: [
      (shape: Glyph.triangle, count: 1, solid: true),
      (shape: Glyph.circle, count: 2, solid: true),
      (shape: Glyph.square, count: 3, solid: false),
      (shape: Glyph.diamond, count: 1, solid: true),
    ],
    odd: 2,
  ),
  (
    tiles: [
      (shape: Glyph.diamond, count: 3, solid: true),
      (shape: Glyph.diamond, count: 1, solid: true),
      (shape: Glyph.diamond, count: 2, solid: true),
      (shape: Glyph.square, count: 2, solid: true),
    ],
    odd: 3,
  ),
];

abstract class OddFlow<T extends StatefulWidget> extends FlowState<T> {
  int? chosen;
  int? pressed;
  double pressAt = -1e9;
  Offset touch = Offset.zero;

  OddBoard? prev;
  int? prevChosen;
  bool? prevVerdict;
  Offset prevTouch = Offset.zero;

  OddBoard get board => oddBoards[round % oddBoards.length];

  void down(int i, Offset local) {
    if (verdict != null) return;
    setState(() {
      pressed = i;
      pressAt = now;
      touch = local;
      keepAlive(300);
    });
  }

  void up() {
    pressed = null;
    keepAlive(300);
  }

  void pick(int i) {
    if (skipVerdict()) return;
    pressed = null;
    // A tap meant for the last board must not land on one not yet visible.
    if (now - enterAt < settleMs) return;
    chosen = i;
    judge(i == board.odd);
  }

  @override
  void onAdvance() {
    prev = board;
    prevChosen = chosen;
    prevVerdict = verdict;
    prevTouch = touch;
    chosen = null;
  }

  String label(int i) {
    final t = board.tiles[i];
    final shape = switch (t.shape) {
      Glyph.circle => 'tròn',
      Glyph.triangle => 'tam giác',
      Glyph.square => 'vuông',
      Glyph.diamond => 'thoi',
    };
    return 'Ô ${i + 1}, ${t.count} hình $shape ${t.solid ? 'đặc' : 'rỗng'}';
  }

  Widget hit(int i, {required Widget child}) => Semantics(
    button: true,
    label: label(i),
    excludeSemantics: true,
    child: GestureDetector(
      key: ValueKey('pick-$i'),
      behavior: HitTestBehavior.opaque,
      onTapDown: (d) => down(i, d.localPosition),
      onTapCancel: up,
      onTap: () => pick(i),
      child: child,
    ),
  );
}

/// One to three shapes, laid out inside the box.
class GlyphsPainter extends CustomPainter {
  const GlyphsPainter(this.tile, this.color, {this.scale = 1});

  final OddTile tile;
  final Color color;
  final double scale;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final c = size.center(Offset.zero);
    final (r, spots) = switch (tile.count) {
      1 => (s * .26, [Offset.zero]),
      2 => (s * .19, [Offset(-s * .23, 0), Offset(s * .23, 0)]),
      _ => (
        s * .17,
        [
          Offset(0, -s * .2),
          Offset(-s * .22, s * .17),
          Offset(s * .22, s * .17),
        ],
      ),
    };
    final paint = Paint()
      ..color = color
      ..isAntiAlias = true
      ..strokeJoin = StrokeJoin.round
      ..style = tile.solid ? PaintingStyle.fill : PaintingStyle.stroke
      ..strokeWidth = r * .32;
    for (final spot in spots) {
      canvas.drawPath(
        glyphPath(
          tile.shape,
          c + spot * scale,
          (tile.solid ? r : r * .86) * scale,
        ),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(GlyphsPainter old) =>
      old.tile != tile || old.color != color || old.scale != scale;
}

Path glyphPath(Glyph g, Offset c, double r) {
  Path poly(List<Offset> pts) =>
      Path()..addPolygon([for (final p in pts) c + p * r], true);
  return switch (g) {
    Glyph.circle => Path()..addOval(Rect.fromCircle(center: c, radius: r)),
    Glyph.square =>
      Path()..addRRect(
        RRect.fromRectAndRadius(
          Rect.fromCircle(center: c, radius: r * .9),
          Radius.circular(r * .16),
        ),
      ),
    Glyph.triangle => poly(const [
      Offset(0, -1),
      Offset(1.08, .86),
      Offset(-1.08, .86),
    ]),
    Glyph.diamond => poly(const [
      Offset(0, -1.18),
      Offset(1.02, 0),
      Offset(0, 1.18),
      Offset(-1.02, 0),
    ]),
  };
}

/// The four-point spark from the app icon.
Path sparkPath(Offset c, double r) {
  final p = Path()..moveTo(c.dx, c.dy - r);
  const pts = [Offset(1, 0), Offset(0, 1), Offset(-1, 0), Offset(0, -1)];
  const inner = [
    Offset(.2, -.2),
    Offset(.2, .2),
    Offset(-.2, .2),
    Offset(-.2, -.2),
  ];
  for (var i = 0; i < 4; i++) {
    final m = c + inner[i] * r, e = c + pts[i] * r;
    p.quadraticBezierTo(m.dx, m.dy, e.dx, e.dy);
  }
  return p..close();
}

/// A tick or a cross, drawn stroke by stroke. The shapes differ, so the
/// verdict never depends on colour.
class MarkPainter extends CustomPainter {
  const MarkPainter(
    this.right,
    this.progress,
    this.color, {
    this.width = .15,
    this.cap = StrokeCap.round,
  });

  final bool right;
  final double progress;
  final Color color;
  final double width;
  final StrokeCap cap;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0 || size.isEmpty) return;
    final s = size.shortestSide;
    final o = size.center(Offset(-s / 2, -s / 2));
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeCap = cap
      ..strokeJoin = cap == StrokeCap.round
          ? StrokeJoin.round
          : StrokeJoin.miter
      ..strokeWidth = s * width;
    void line(List<Offset> pts, double t) {
      if (t <= 0) return;
      final path = Path()..moveTo(o.dx + pts[0].dx * s, o.dy + pts[0].dy * s);
      for (final p in pts.skip(1)) {
        path.lineTo(o.dx + p.dx * s, o.dy + p.dy * s);
      }
      final metric = path.computeMetrics().first;
      canvas.drawPath(metric.extractPath(0, metric.length * t), paint);
    }

    if (right) {
      line(const [
        Offset(.16, .54),
        Offset(.41, .77),
        Offset(.85, .25),
      ], progress);
    } else {
      line(const [
        Offset(.22, .22),
        Offset(.78, .78),
      ], (progress * 2).clamp(0, 1));
      line(const [
        Offset(.78, .22),
        Offset(.22, .78),
      ], (progress * 2 - 1).clamp(0, 1));
    }
  }

  @override
  bool shouldRepaint(MarkPainter old) =>
      old.progress != progress || old.right != right || old.color != color;
}

// Remember the cells --------------------------------------------------------

const gridBoards = <Set<int>>[
  {1, 4, 10, 15},
  {2, 5, 8, 14},
  {0, 6, 9, 11},
];

const gridSide = 4;

enum GridPhase { show, recall }

abstract class GridFlow<T extends StatefulWidget> extends FlowState<T> {
  static const double showMs = 850;

  /// Cells the player opened, in order, with the time of each.
  final opened = <int, double>{};
  int? miss;
  double missAt = -1e9;
  Offset touch = Offset.zero;

  Set<int>? prevTargets;
  Map<int, double> prevOpened = {};
  int? prevMiss;
  bool? prevVerdict;

  Set<int> get targets => gridBoards[round % gridBoards.length];
  GridPhase get phase =>
      now - enterAt < showMs ? GridPhase.show : GridPhase.recall;

  /// Ms since the cells closed again.
  double get sinceHide => since(enterAt + showMs);

  @override
  void onFrame() {
    session.frozen = verdict == null && phase == GridPhase.show;
    // One last build so the closed state is drawn even with motion off.
    if ((now - enterAt - showMs).abs() < 40) keepAlive(500);
  }

  void open(int i, Offset local) {
    if (skipVerdict()) return;
    if (phase == GridPhase.show || opened.containsKey(i)) return;
    setState(() {
      touch = local;
      if (targets.contains(i)) {
        HapticFeedback.selectionClick();
        opened[i] = now;
        keepAlive(700);
        if (opened.length == targets.length) judge(true);
      } else {
        miss = i;
        missAt = now;
        judge(false);
      }
    });
  }

  @override
  void onAdvance() {
    prevTargets = targets;
    prevOpened = Map.of(opened);
    prevMiss = miss;
    prevVerdict = verdict;
    opened.clear();
    miss = null;
  }

  Widget hit(int i, {required Widget child}) => Semantics(
    button: true,
    label:
        'Hàng ${i ~/ gridSide + 1}, cột ${i % gridSide + 1}'
        '${opened.containsKey(i) ? ', đúng' : ''}',
    excludeSemantics: true,
    child: GestureDetector(
      key: ValueKey('cell-$i'),
      behavior: HitTestBehavior.opaque,
      onTapDown: (d) => open(i, d.localPosition),
      child: child,
    ),
  );
}

// Build words ---------------------------------------------------------------

const wordRack = ['C', 'H', 'À', 'O', 'N', 'B'];
const wordList = {'CHÀO', 'NHÀ', 'BÀN', 'BÀO', 'CÀO', 'HÀO', 'CHÀ', 'HÀN'};

abstract class WordFlow<T extends StatefulWidget> extends FlowState<T> {
  final picked = <int>[];
  final found = <String>['BÀO', 'CÀO'];

  /// When each letter last started moving, and where from.
  final moveAt = List.filled(wordRack.length, -1e9);
  final moveFrom = List<Offset?>.filled(wordRack.length, null);
  int? pressed;
  String lastWord = '';
  List<int> lastPicked = const [];
  bool? prevVerdict;

  String get word => [for (final i in picked) wordRack[i]].join();

  /// Where letter [i] sits right now; options give their own geometry.
  Offset spot(int i);

  void _start(int i) {
    moveFrom[i] = spot(i);
    moveAt[i] = now;
  }

  void toggle(int i) {
    if (skipVerdict()) return;
    HapticFeedback.selectionClick();
    setState(() {
      final at = picked.indexOf(i);
      if (at >= 0) {
        for (final j in picked.skip(at)) {
          _start(j);
        }
        picked.removeAt(at);
      } else {
        _start(i);
        picked.add(i);
      }
      keepAlive(600);
    });
  }

  void submit() {
    if (skipVerdict() || picked.length < 2) return;
    lastWord = word;
    judge(wordList.contains(lastWord) && !found.contains(lastWord));
  }

  @override
  void onAdvance() {
    prevVerdict = verdict;
    lastPicked = List.of(picked);
    for (final i in picked) {
      _start(i);
    }
    picked.clear();
    if (verdict == true) found.add(lastWord);
  }

  Widget letterHit(int i, {required Widget child}) => Semantics(
    button: true,
    selected: picked.contains(i),
    label: 'Chữ ${wordRack[i]}',
    excludeSemantics: true,
    child: GestureDetector(
      key: ValueKey('letter-$i'),
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() {
        pressed = i;
        keepAlive(200);
      }),
      // The next frame redraws; a cancel can arrive while closing.
      onTapCancel: () {
        pressed = null;
        keepAlive(200);
      },
      onTap: () {
        pressed = null;
        toggle(i);
      },
      child: child,
    ),
  );
}

// Text ----------------------------------------------------------------------

String clock(double ms) {
  final s = (ms / 1000).ceil();
  return '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';
}

const tabular = [FontFeature.tabularFigures()];

TextStyle nunito(
  double size,
  FontWeight weight,
  Color color, {
  double h = 1.15,
}) => TextStyle(
  fontFamily: 'Nunito',
  fontFamilyFallback: const ['Roboto'],
  fontSize: size,
  fontWeight: weight,
  fontVariations: [FontVariation('wght', weight.value.toDouble())],
  color: color,
  height: h,
  letterSpacing: size > 30 ? -size * .02 : 0,
  fontFeatures: tabular,
  decoration: TextDecoration.none,
);

TextStyle baloo(double size, Color color, {double h = 1.1}) => TextStyle(
  fontFamily: 'Baloo 2',
  fontFamilyFallback: const ['Nunito', 'Roboto'],
  fontSize: size,
  fontWeight: FontWeight.w800,
  fontVariations: const [FontVariation('wght', 800)],
  color: color,
  height: h,
  fontFeatures: tabular,
  decoration: TextDecoration.none,
);

/// Headlines may grow with the text setting, but only to 1.5x: they are
/// already large and the board must stay on screen.
class Headline extends StatelessWidget {
  const Headline(this.text, this.style, {super.key, this.align});

  final String text;
  final TextStyle style;
  final TextAlign? align;

  @override
  Widget build(BuildContext context) => MediaQuery.withClampedTextScaling(
    maxScaleFactor: 1.5,
    child: Semantics(
      header: true,
      child: Text(text, style: style, textAlign: align),
    ),
  );
}

/// Text that has to live inside a fixed piece of the board.
class Fit extends StatelessWidget {
  const Fit(this.text, this.style, {super.key});

  final String text;
  final TextStyle style;

  @override
  Widget build(BuildContext context) => FittedBox(
    fit: BoxFit.scaleDown,
    child: Text(text, style: style),
  );
}
