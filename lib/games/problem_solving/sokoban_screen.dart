import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import '../framework/play/play.dart';
import '../framework/puzzle_levels.dart';
import 'machine_round.dart';
import 'sokoban_rules.dart';
import 'sokoban_session.dart';
import '../../core/design/motion.dart';
import '../../core/audio/haptics.dart';

class SokobanScreen extends StatelessWidget {
  const SokobanScreen({
    super.key,
    required this.initialSeed,
    required this.store,
    this.levelStore,
  });

  final int initialSeed;
  final SokobanStore store;
  final PuzzleLevelStore? levelStore;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<SokobanRun, SokobanSession, SokobanConflict>(
      initialSeed: initialSeed,
      levelStore: levelStore,
      levelGameId: SokobanDeck.gameId,
      progress: (run) => run.boxes.isEmpty
          ? null
          : run.boxes.where(run.level.goals.contains).length / run.boxes.length,
      levelDifficulty: (seed, tier) =>
          SokobanDeck(
            seed: seed,
            tier: SokobanTier.values[tier],
          ).levels.fold<double>(
            0,
            (sum, l) =>
                sum +
                l.boxes.length * 10 +
                (l.size * l.size - l.walls.length) / 4,
          ),
      title: copy.sokobanTitle,
      introduction: copy.sokobanIntro,
      resultTitle: copy.sokobanResult,
      resultSummary: (copy, run) =>
          copy.sokobanSummary(run.totalCorrect, run.roundCount),
      tierDescription: (index) {
        final tier = SokobanTier.values[index];
        return copy.sokobanScope(tier.rounds, tier.boxes, tier.size - 2);
      },
      practice: () => SokobanRun(SokobanDeck.practice()),
      playRound: _play,
      actions: (
        active: store.activeSokoban,
        latest: store.latestSokoban,
        start: (seed, tier) =>
            store.startSokoban(seed: seed, tier: SokobanTier.values[tier]),
        save: (session, action, elapsed) =>
            store.saveSokoban(session, action, activeMs: elapsed),
        saveTime: store.saveSokobanTime,
        discard: store.discardSokoban,
      ),
    );
  }
}

/// Positions as row-column pairs counted inside the outer wall.
String cells(Iterable<int> list, int size) =>
    (list.toList()..sort()).map((c) => '${c ~/ size}-${c % size}').join(' ');

String boardText(AppLocalizations copy, SokobanRun run) {
  final level = run.level;
  final inner = [
    for (final wall in level.walls)
      if (wall ~/ level.size > 0 &&
          wall ~/ level.size < level.size - 1 &&
          wall % level.size > 0 &&
          wall % level.size < level.size - 1)
        wall,
  ];
  return copy.sokobanBoard(
    cells([run.player], level.size),
    cells(run.boxes, level.size),
    cells(level.goals, level.size),
    inner.isEmpty ? copy.sokobanNone : cells(inner, level.size),
  );
}

PlayRound _play(
  BuildContext context,
  SokobanRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final level = run.level;
  const moves = [Move.up, Move.right, Move.down, Move.left];
  return machineRound(
    context,
    run: run,
    act: act,
    prompt: copy.sokobanPrompt,
    solved: copy.sokobanCorrect(run.moves),
    failed: copy.sokobanIncorrect,
    note: copy.sokobanProgress(
      run.boxes.where(level.goals.contains).length,
      level.goals.length,
      run.moves,
    ),
    help: MediaQuery.sizeOf(context).shortestSide < 600 && !run.exhausted
        ? null
        : copy.sokobanHelp,
    exhausted: run.exhausted,
    undo: (copy.sokobanUndo, SokobanRun.undoAction),
    quiet: [
      (copy.sokobanRestart, SokobanRun.restartAction),
      (copy.sokobanGiveUp, SokobanRun.giveUpAction),
    ],
    minBoard: 340,
    board: (send, press) => ArrowKeys(
      onMove: (move) => press(SokobanRun.moveAction(move))?.call(),
      child: BoardAndPad(
        padHeight: 58,
        pad: (_) => ArrowPad(
          label: copy.sokobanMove,
          // They stay up beside a wall too: keys that rise and sink with
          // every step would only distract.
          press: (direction) => run.reviewing
              ? null
              : () => press(SokobanRun.moveAction(moves[direction]))?.call(),
        ),
        board: _Yard(run: run, press: press),
      ),
    ),
  );
}

/// The yard seen from above: walls, goals, crates and the player.
class _Yard extends StatefulWidget {
  const _Yard({required this.run, required this.press});

  final SokobanRun run;
  final MachinePress press;

  @override
  State<_Yard> createState() => _YardState();
}

class _YardState extends State<_Yard> {
  /// The crates in an order of their own, so each slides from its last place.
  late final _crates = widget.run.boxes.toList();

  @override
  void didUpdateWidget(_Yard old) {
    super.didUpdateWidget(old);
    final now = widget.run.boxes;
    final fresh = now.difference(_crates.toSet()).toList();
    for (var i = 0; i < _crates.length; i++) {
      if (!now.contains(_crates[i]) && fresh.isNotEmpty) {
        _crates[i] = fresh.removeAt(0);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final run = widget.run, press = widget.press;
    final level = run.level;
    final n = level.size;
    return Semantics(
      container: true,
      liveRegion: true,
      label: boardText(copy, run),
      excludeSemantics: true,
      child: PlayScene(
        pad: 0,
        tray: false,
        wrap: (size, scene) => SwipeMoves(
          onMove: (move) => press(SokobanRun.moveAction(move))?.call(),
          child: scene,
        ),
        painter: (size, tone) => _YardPainter(level, tone),
        layers: (size) {
          final cell = size.width / n;
          Rect at(int i, double inset) => Rect.fromLTWH(
            (i % n) * cell,
            (i ~/ n) * cell,
            cell,
            cell,
          ).deflate(cell * inset);
          return [
            for (final (i, box) in _crates.indexed)
              SceneMove(
                key: ValueKey('crate-$i'),
                rect: at(box, .08),
                child: _Crate(level.goals.contains(box)),
              ),
            SceneMove(
              key: const ValueKey('player'),
              rect: at(run.player, .1),
              child: SceneSlab(
                face: PlayTone.letter(1),
                round: true,
                child: Icon(
                  Icons.person_rounded,
                  color: PlayTone.onFace,
                  size: cell * .54,
                ),
              ),
            ),
          ];
        },
      ),
    );
  }
}

/// A crate; on its goal it is lit and carries a tick.
class _Crate extends StatelessWidget {
  const _Crate(this.home);

  final bool home;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) => SceneSlab(
      face: home ? PlayTone.pop : const Color(0xffe0a365),
      child: home
          ? VerdictMark(true, 1, PlayTone.onFace, box.maxWidth * .4)
          : Icon(
              Icons.inventory_2_outlined,
              color: PlayTone.onFace,
              size: box.maxWidth * .56,
            ),
    ),
  );
}

class _YardPainter extends CustomPainter {
  const _YardPainter(this.level, this.tone);

  final SokobanLevel level;
  final PlayTone tone;

  @override
  void paint(Canvas canvas, Size size) {
    final n = level.size;
    final cell = size.width / n;
    canvas.drawRRect(
      RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(18)),
      Paint()..color = tone.well,
    );
    final wall = Color.lerp(tone.well, tone.ink, tone.dark ? .34 : .5)!;
    for (var i = 0; i < n * n; i++) {
      final rect = Rect.fromLTWH(
        (i % n) * cell,
        (i ~/ n) * cell,
        cell,
        cell,
      ).deflate(1.5);
      final round = RRect.fromRectAndRadius(rect, Radius.circular(cell * .16));
      if (level.walls.contains(i)) {
        canvas
          ..drawRRect(round, Paint()..color = PlayTone.edge(wall))
          ..drawRRect(
            RRect.fromLTRBR(
              rect.left,
              rect.top,
              rect.right,
              rect.bottom - cell * .1,
              Radius.circular(cell * .16),
            ),
            Paint()..color = wall,
          );
        continue;
      }
      canvas.drawRRect(round, Paint()..color = tone.ground);
      if (level.goals.contains(i)) {
        canvas
          ..drawCircle(
            rect.center,
            cell * .27,
            Paint()
              ..color = tone.ink
              ..style = PaintingStyle.stroke
              ..strokeWidth = cell * .08,
          )
          ..drawCircle(rect.center, cell * .09, Paint()..color = tone.ink);
      }
    }
  }

  @override
  bool shouldRepaint(_YardPainter old) =>
      old.level != level || old.tone != tone;
}

/// Arrow keys move while the board is shown, whichever control has focus, so
/// a button that becomes disabled never swallows the next key.
class ArrowKeys extends StatefulWidget {
  const ArrowKeys({super.key, required this.onMove, required this.child});

  final ValueChanged<Move> onMove;
  final Widget child;

  @override
  State<ArrowKeys> createState() => _ArrowKeysState();
}

class _ArrowKeysState extends State<ArrowKeys> {
  static final _keys = {
    LogicalKeyboardKey.arrowUp: Move.up,
    LogicalKeyboardKey.arrowRight: Move.right,
    LogicalKeyboardKey.arrowDown: Move.down,
    LogicalKeyboardKey.arrowLeft: Move.left,
  };

  bool _handle(KeyEvent event) {
    final move = _keys[event.logicalKey];
    if (event is! KeyDownEvent || move == null) return false;
    widget.onMove(move);
    return true;
  }

  @override
  void initState() {
    super.initState();
    HardwareKeyboard.instance.addHandler(_handle);
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_handle);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Swipes on a board move like arrow keys: the drag's dominant axis and
/// sign pick the direction, and short drags are ignored.
class SwipeMoves extends StatefulWidget {
  const SwipeMoves({super.key, required this.onMove, required this.child});

  final ValueChanged<Move> onMove;
  final Widget child;

  static const minDistance = 24.0;

  @override
  State<SwipeMoves> createState() => _SwipeMovesState();
}

class _SwipeMovesState extends State<SwipeMoves>
    with SingleTickerProviderStateMixin {
  var _delta = Offset.zero;
  var _axis = Offset.zero;
  late final AnimationController _pull;

  @override
  void initState() {
    super.initState();
    _pull = AnimationController.unbounded(vsync: this);
  }

  /// The board leans a little toward the finger (at most 14 px), then
  /// springs back carrying the release velocity, so the swipe feels physical.
  static const _spring = SpringDescription(
    mass: 1,
    stiffness: 520,
    damping: 26,
  );

  @override
  void dispose() {
    _pull.dispose();
    super.dispose();
  }

  void _end(DragEndDetails details) {
    final d = _delta;
    final v = details.velocity.pixelsPerSecond;
    // A quick flick counts even when it is short.
    final flick = v.distance > 900;
    if (d.distance >= SwipeMoves.minDistance || flick) {
      final basis = d.distance >= SwipeMoves.minDistance ? d : v;
      final move = basis.dx.abs() > basis.dy.abs()
          ? (basis.dx > 0 ? Move.right : Move.left)
          : (basis.dy > 0 ? Move.down : Move.up);
      widget.onMove(move);
      Haptics.selection();
      // A short knock in the move's direction, then a spring back.
      if (!Motion.still(context)) {
        _axis = switch (move) {
          Move.right => const Offset(1, 0),
          Move.left => const Offset(-1, 0),
          Move.down => const Offset(0, 1),
          Move.up => const Offset(0, -1),
        };
        _pull.value = math.max(_pull.value, 8);
      }
    }
    final along = _axis == Offset.zero
        ? 0.0
        : (v.dx * _axis.dx + v.dy * _axis.dy) / 4;
    _pull.animateWith(SpringSimulation(_spring, _pull.value, 0, along));
  }

  @override
  Widget build(BuildContext context) {
    final still = Motion.still(context);
    return RawGestureDetector(
      behavior: HitTestBehavior.opaque,
      excludeFromSemantics: true,
      gestures: {
        _FirstPan: GestureRecognizerFactoryWithHandlers<_FirstPan>(
          _FirstPan.new,
          (pan) => pan
            ..onStart = (_) {
              _delta = Offset.zero;
              _pull.stop();
            }
            ..onUpdate = (details) {
              _delta += details.delta;
              if (still) return;
              _axis = _delta.dx.abs() > _delta.dy.abs()
                  ? Offset(_delta.dx.sign, 0)
                  : Offset(0, _delta.dy.sign);
              _pull.value = (_delta.distance * .25).clamp(0, 14);
            }
            ..onEnd = _end,
        ),
      },
      child: AnimatedBuilder(
        animation: _pull,
        builder: (context, child) =>
            Transform.translate(offset: _axis * _pull.value, child: child),
        child: widget.child,
      ),
    );
  }
}

/// Takes a swipe before the page can scroll away with it.
class _FirstPan extends PanGestureRecognizer {
  @override
  bool hasSufficientGlobalDistanceToAccept(
    PointerDeviceKind pointerDeviceKind,
    double? deviceTouchSlop,
  ) => globalDistanceMoved.abs() > 9;
}
