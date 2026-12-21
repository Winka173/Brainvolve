import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/design/motion.dart';
import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import '../problem_solving/sokoban_rules.dart' show Move;
import '../problem_solving/sokoban_screen.dart' show SwipeMoves;
import 'tile_merge_rules.dart';
import 'tile_merge_session.dart';

class TileMergeScreen extends StatelessWidget {
  const TileMergeScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final TileMergeStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      TileMergeRun,
      TileMergeSession,
      TileMergeConflict
    >(
      initialSeed: initialSeed,
      title: copy.tileMergeTitle,
      introduction: copy.tileMergeIntro,
      resultTitle: copy.tileMergeResult,
      resultSummary: (copy, run) => copy.tileMergeSummary(run.best, run.moves),
      tierDescription: (index) {
        final tier = TileMergeTier.values[index];
        return copy.tileMergeScope(tier.target, tier.moveLimit);
      },
      practice: () => TileMergeRun(TileMergeDeck.practice()),
      buildBoard: _board,
      actions: (
        active: store.activeTileMerge,
        latest: store.latestTileMerge,
        start: (seed, tier) =>
            store.startTileMerge(seed: seed, tier: TileMergeTier.values[tier]),
        save: (session, action, elapsed) =>
            store.saveTileMerge(session, action, activeMs: elapsed),
        saveTime: store.saveTileMergeTime,
        discard: store.discardTileMerge,
      ),
    );
  }
}

Color _tileColour(int v) => switch (v) {
  2 => const Color(0xff93c5fd),
  4 => const Color(0xff6ee7b7),
  8 => const Color(0xfffde68a),
  16 => const Color(0xfffdba74),
  32 => const Color(0xfffb923c),
  64 => const Color(0xfff87171),
  128 => const Color(0xfff472b6),
  256 => const Color(0xffc084fc),
  512 => const Color(0xff818cf8),
  _ => const Color(0xff4338ca),
};

List<Widget> _board(
  BuildContext context,
  TileMergeRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final input = run.reviewing ? null : act;
  void send(String a) {
    if (input != null && run.canApply(a)) input(a);
  }

  String letter(Move m) => switch (m) {
    Move.up => 'u',
    Move.down => 'd',
    Move.left => 'l',
    Move.right => 'r',
  };
  return [
    Semantics(
      liveRegion: true,
      child: ChoiceHeading(
        run.reviewing
            ? (run.correct
                  ? copy.tileMergeReached(run.deck.tier.target)
                  : copy.tileMergeEnded(run.best))
            : copy.tileMergeStatus(run.best, run.movesLeft),
      ),
    ),
    const SizedBox(height: 12),
    Focus(
      autofocus: true,
      includeSemantics: false,
      onKeyEvent: (node, event) {
        if (event is! KeyDownEvent) return KeyEventResult.ignored;
        final a = switch (event.logicalKey) {
          LogicalKeyboardKey.arrowUp => 'u',
          LogicalKeyboardKey.arrowDown => 'd',
          LogicalKeyboardKey.arrowLeft => 'l',
          LogicalKeyboardKey.arrowRight => 'r',
          _ => null,
        };
        if (a == null || input == null || !run.canApply(a)) {
          return KeyEventResult.ignored;
        }
        input(a);
        return KeyEventResult.handled;
      },
      child: SwipeMoves(
        onMove: (m) => send(letter(m)),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final size = math.min(constraints.maxWidth, 340.0);
            return Center(
              child: Semantics(
                container: true,
                label: copy.tileMergeBoard(
                  [
                    for (var r = 0; r < 4; r++)
                      run.board
                          .sublist(r * 4, r * 4 + 4)
                          .map((v) => v == 0 ? '-' : '$v')
                          .join(' '),
                  ].join(', '),
                ),
                child: Container(
                  width: size,
                  height: size,
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: const Color(0xffcbd5e1),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: GridView.count(
                    crossAxisCount: 4,
                    physics: const NeverScrollableScrollPhysics(),
                    padding: EdgeInsets.zero,
                    children: [
                      for (var i = 0; i < 16; i++)
                        _Tile(value: run.board[i], fresh: i == run.lastSpawn),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    ),
    if (!run.reviewing) ...[
      const SizedBox(height: 12),
      Wrap(
        alignment: WrapAlignment.center,
        spacing: 8,
        children: [
          for (final (a, icon, label) in [
            ('l', Icons.arrow_back_rounded, copy.tileMergeLeft),
            ('u', Icons.arrow_upward_rounded, copy.tileMergeUp),
            ('d', Icons.arrow_downward_rounded, copy.tileMergeDown),
            ('r', Icons.arrow_forward_rounded, copy.tileMergeRight),
          ])
            IconButton.outlined(
              tooltip: label,
              onPressed: input != null && run.canApply(a)
                  ? () => send(a)
                  : null,
              icon: Icon(icon),
            ),
        ],
      ),
    ],
  ];
}

/// A tile pops in when it is new or when its value changes (a merge).
class _Tile extends StatelessWidget {
  const _Tile({required this.value, required this.fresh});

  final int value;
  final bool fresh;

  @override
  Widget build(BuildContext context) {
    final face = Container(
      margin: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: value == 0 ? const Color(0xffe2e8f0) : null,
        // Each value is a glossy candy tile with a coloured shadow.
        gradient: value == 0
            ? null
            : LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color.lerp(_tileColour(value), Colors.white, .35)!,
                  _tileColour(value),
                ],
              ),
        boxShadow: value == 0
            ? null
            : [
                BoxShadow(
                  color: _tileColour(value).withValues(alpha: .55),
                  blurRadius: 6,
                  offset: const Offset(0, 3),
                ),
              ],
        borderRadius: BorderRadius.circular(10),
      ),
      alignment: Alignment.center,
      child: value == 0
          ? null
          : FittedBox(
              child: Padding(
                padding: const EdgeInsets.all(6),
                child: Text(
                  '$value',
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 24,
                    color: value >= 512
                        ? Colors.white
                        : const Color(0xff1f2937),
                  ),
                ),
              ),
            ),
    );
    if (value == 0 || Motion.still(context)) return face;
    return TweenAnimationBuilder<double>(
      key: ValueKey('$value-$fresh'),
      tween: Tween(begin: fresh ? .4 : 1.15, end: 1),
      duration: Motion.of(context, MotionToken.fastSpatial),
      curve: MotionToken.fastSpatial.curve,
      builder: (context, t, child) => Transform.scale(scale: t, child: child),
      child: face,
    );
  }
}
