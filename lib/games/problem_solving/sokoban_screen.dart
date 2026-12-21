import 'dart:math' as math;

import '../framework/candy_mark.dart';
import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/buffered_round_input.dart';
import '../framework/choice_training_screen.dart';
import '../framework/puzzle_levels.dart';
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
      ruleLine: (copy) => copy.ruleSokoban,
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
      buildBoard: (context, run, act) => [
        BufferedRoundInput(
          key: ValueKey(run.round),
          run: run,
          send: act,
          builder: (context, submit) => _SokobanBoard(run, submit),
        ),
      ],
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

class _SokobanBoard extends StatelessWidget {
  const _SokobanBoard(this.run, this.submit);

  final SokobanRun run;
  final ValueChanged<String> submit;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final level = run.level;
    final n = level.size;
    VoidCallback? perform(String action) =>
        run.canApply(action) ? () => submit(action) : null;
    return ArrowKeys(
      onMove: (move) => perform(SokobanRun.moveAction(move))?.call(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ChoiceHeading(
            !run.reviewing
                ? copy.sokobanPrompt
                : run.correct
                ? copy.sokobanCorrect(run.moves)
                : copy.sokobanIncorrect,
          ),
          const SizedBox(height: 4),
          Text(
            copy.sokobanProgress(
              run.boxes.where(level.goals.contains).length,
              level.goals.length,
              run.moves,
            ),
          ),
          const SizedBox(height: 8),
          Center(
            child: SwipeMoves(
              onMove: (move) => perform(SokobanRun.moveAction(move))?.call(),
              child: Semantics(
                container: true,
                liveRegion: true,
                label: boardText(copy, run),
                excludeSemantics: true,
                child: Column(
                  children: [
                    for (var r = 0; r < n; r++)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (var c = 0; c < n; c++)
                            _Square(run: run, cell: r * n + c, colors: colors),
                        ],
                      ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          if (!run.reviewing) ...[
            Center(
              child: Wrap(
                spacing: 6,
                runSpacing: 6,
                alignment: WrapAlignment.center,
                children: [
                  for (final (move, icon, label) in [
                    (Move.up, Icons.arrow_upward, copy.directionRushUp),
                    (Move.left, Icons.arrow_back, copy.directionRushLeft),
                    (Move.down, Icons.arrow_downward, copy.directionRushDown),
                    (Move.right, Icons.arrow_forward, copy.directionRushRight),
                  ])
                    OutlinedButton.icon(
                      onPressed: perform(SokobanRun.moveAction(move)),
                      icon: Icon(icon),
                      label: Text(copy.sokobanMove(label)),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            Text(copy.sokobanHelp),
            if (run.exhausted) Text(copy.spatialGridLimit),
            Wrap(
              spacing: 8,
              children: [
                TextButton(
                  onPressed: perform(SokobanRun.undoAction),
                  child: Text(copy.sokobanUndo),
                ),
                TextButton(
                  onPressed: perform(SokobanRun.restartAction),
                  child: Text(copy.sokobanRestart),
                ),
              ],
            ),
            OutlinedButton(
              onPressed: perform(SokobanRun.giveUpAction),
              child: Text(copy.sokobanGiveUp),
            ),
          ],
        ],
      ),
    );
  }
}

class _Square extends StatelessWidget {
  const _Square({required this.run, required this.cell, required this.colors});

  final SokobanRun run;
  final int cell;
  final ColorScheme colors;

  @override
  Widget build(BuildContext context) {
    final level = run.level;
    final wall = level.walls.contains(cell);
    final goal = level.goals.contains(cell);
    final box = run.boxes.contains(cell);
    // Materials: brick walls, tiled floor, wooden crates; a crate on a
    // goal turns gold and glows.
    return Container(
      width: 40,
      height: 40,
      margin: const EdgeInsets.all(.5),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        gradient: wall
            ? const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xffb45f3c), Color(0xff7c3a22)],
              )
            : LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  colors.surfaceContainerLow,
                  colors.surfaceContainerHigh,
                ],
              ),
        border: goal
            ? Border.all(color: colors.tertiary, width: 3)
            : wall
            ? const Border(
                top: BorderSide(color: Color(0xffd9a07f), width: 1.5),
                bottom: BorderSide(color: Color(0xff5a2614), width: 2),
              )
            : null,
      ),
      child: box
          ? Container(
              width: 30,
              height: 30,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: goal
                      ? const [Color(0xffffe066), Color(0xfff59e0b)]
                      : const [Color(0xffe8b87a), Color(0xffb07a3c)],
                ),
                border: Border.all(
                  color: goal
                      ? const Color(0xffb45309)
                      : const Color(0xff7a4f1d),
                  width: 1.5,
                ),
                borderRadius: BorderRadius.circular(5),
                boxShadow: [
                  BoxShadow(
                    color: goal
                        ? const Color(0x99f59e0b)
                        : const Color(0x40000000),
                    blurRadius: goal ? 10 : 3,
                    offset: Offset(0, goal ? 0 : 2),
                  ),
                ],
              ),
              child: Icon(
                goal ? CandyIcons.check : Icons.inventory_2_outlined,
                size: 18,
                color: goal ? const Color(0xff5c3a00) : const Color(0xff4a2e0c),
              ),
            )
          : cell == run.player
          ? Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  center: const Alignment(-.3, -.4),
                  colors: [
                    Color.lerp(colors.primary, Colors.white, .4)!,
                    colors.primary,
                  ],
                ),
                boxShadow: [
                  BoxShadow(
                    color: colors.primary.withValues(alpha: .4),
                    blurRadius: 6,
                  ),
                ],
              ),
              child: Icon(Icons.person, color: colors.onPrimary, size: 20),
            )
          : null,
    );
  }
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
  late final _pull = AnimationController.unbounded(vsync: this);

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
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onPanStart: (_) {
        _delta = Offset.zero;
        _pull.stop();
      },
      onPanUpdate: (details) {
        _delta += details.delta;
        if (still) return;
        _axis = _delta.dx.abs() > _delta.dy.abs()
            ? Offset(_delta.dx.sign, 0)
            : Offset(0, _delta.dy.sign);
        _pull.value = (_delta.distance * .25).clamp(0, 14);
      },
      onPanEnd: _end,
      child: AnimatedBuilder(
        animation: _pull,
        builder: (context, child) =>
            Transform.translate(offset: _axis * _pull.value, child: child),
        child: widget.child,
      ),
    );
  }
}
