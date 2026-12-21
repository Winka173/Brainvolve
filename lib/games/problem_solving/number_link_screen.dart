import 'dart:math' as math;

import '../framework/candy_mark.dart';
import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import '../framework/puzzle_levels.dart';
import 'number_link_rules.dart';
import 'number_link_session.dart';

class NumberLinkScreen extends StatelessWidget {
  const NumberLinkScreen({
    super.key,
    required this.initialSeed,
    required this.store,
    this.levelStore,
  });

  final int initialSeed;
  final NumberLinkStore store;
  final PuzzleLevelStore? levelStore;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      NumberLinkRun,
      NumberLinkSession,
      NumberLinkConflict
    >(
      initialSeed: initialSeed,
      levelStore: levelStore,
      levelGameId: NumberLinkDeck.gameId,
      levelDifficulty: (seed, tier) =>
          NumberLinkDeck(seed: seed, tier: NumberLinkTier.values[tier]).puzzles
              .fold<int>(
                0,
                (sum, p) =>
                    sum + p.solution.fold<int>(0, (s, path) => s + path.length),
              )
              .toDouble(),
      ruleLine: (copy) => copy.ruleNumberLink,
      title: copy.numberLinkTitle,
      introduction: copy.numberLinkIntro,
      resultTitle: copy.numberLinkResult,
      resultSummary: (copy, run) =>
          copy.gridSolvedCount(run.solvedCount, run.roundCount),
      tierDescription: (index) {
        final tier = NumberLinkTier.values[index];
        return copy.numberLinkScope(tier.rounds, tier.size, tier.pairs);
      },
      practice: () => NumberLinkRun(NumberLinkDeck.practice()),
      buildBoard: _board,
      actions: (
        active: store.activeNumberLink,
        latest: store.latestNumberLink,
        start: (seed, tier) => store.startNumberLink(
          seed: seed,
          tier: NumberLinkTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveNumberLink(session, action, activeMs: elapsed),
        saveTime: store.saveNumberLinkTime,
        discard: store.discardNumberLink,
      ),
    );
  }
}

const _pairColours = [
  Color(0xffef4444),
  Color(0xff3b82f6),
  Color(0xff22c55e),
  Color(0xfff59e0b),
  Color(0xffa855f7),
  Color(0xff14b8a6),
  Color(0xffec4899),
];

List<Widget> _board(
  BuildContext context,
  NumberLinkRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final input = run.reviewing ? null : act;
  void send(String a) {
    if (input != null && run.canApply(a)) input(a);
  }

  final pairs = run.puzzle.ends.length;
  final linked = [
    for (var p = 1; p <= pairs; p++)
      if (run.linked(p)) p,
  ].length;
  return [
    Semantics(
      liveRegion: true,
      child: ChoiceHeading(
        run.reviewing
            ? (run.correct ? copy.gridSolved : copy.numberLinkChecked)
            : copy.numberLinkStatus(linked, pairs),
      ),
    ),
    const SizedBox(height: 12),
    _LinkGrid(run: run, send: input == null ? null : send),
    if (!run.reviewing) ...[
      const SizedBox(height: 12),
      Wrap(
        alignment: WrapAlignment.center,
        spacing: 8,
        runSpacing: 8,
        children: [
          OutlinedButton.icon(
            onPressed: run.canApply(NumberLinkRun.undoAction) && input != null
                ? () => send(NumberLinkRun.undoAction)
                : null,
            icon: const Icon(Icons.undo_rounded),
            label: Text(copy.gridUndo),
          ),
          OutlinedButton.icon(
            onPressed:
                run.canApply(NumberLinkRun.restartAction) && input != null
                ? () => send(NumberLinkRun.restartAction)
                : null,
            icon: const Icon(Icons.restart_alt_rounded),
            label: Text(copy.gridRestart),
          ),
          FilledButton.icon(
            onPressed: input != null
                ? () => send(NumberLinkRun.checkAction)
                : null,
            icon: const Icon(CandyIcons.check),
            label: Text(copy.gridCheck),
          ),
        ],
      ),
    ],
  ];
}

class _LinkGrid extends StatefulWidget {
  const _LinkGrid({required this.run, required this.send});

  final NumberLinkRun run;
  final ValueChanged<String>? send;

  @override
  State<_LinkGrid> createState() => _LinkGridState();
}

class _LinkGridState extends State<_LinkGrid> {
  double _cell = 0;
  int? _last;

  int? _at(Offset p) {
    final n = widget.run.puzzle.size;
    final c = (p.dx / _cell).floor(), r = (p.dy / _cell).floor();
    return c < 0 || r < 0 || c >= n || r >= n ? null : r * n + c;
  }

  void _visit(Offset p) {
    final cell = _at(p);
    if (cell == null || cell == _last) return;
    _last = cell;
    widget.send?.call(NumberLinkRun.cellAction(cell));
  }

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final run = widget.run;
    final p = run.puzzle;
    final n = p.size;
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = math.min(constraints.maxWidth, 380.0);
        _cell = size / n;
        return Center(
          child: Semantics(
            container: true,
            label: copy.gridBoard(n, n),
            child: Listener(
              onPointerDown: (e) {
                _last = null;
                _visit(e.localPosition);
              },
              onPointerMove: (e) => _visit(e.localPosition),
              child: SizedBox.square(
                dimension: size,
                child: CustomPaint(
                  painter: _PathPainter(run, _cell),
                  child: GridView.count(
                    crossAxisCount: n,
                    physics: const NeverScrollableScrollPhysics(),
                    padding: EdgeInsets.zero,
                    children: [
                      for (var c = 0; c < n * n; c++)
                        Semantics(
                          button: true,
                          label: copy.gridCellLabel(
                            c ~/ n + 1,
                            c % n + 1,
                            p.endAt(c) != 0
                                ? copy.numberLinkEnd(p.endAt(c))
                                : run.ownerOf(c) != 0
                                ? copy.numberLinkPath(run.ownerOf(c))
                                : copy.gridEmpty,
                          ),
                          excludeSemantics: true,
                          onTap: widget.send == null
                              ? null
                              : () => widget.send!(NumberLinkRun.cellAction(c)),
                          child: Container(
                            margin: const EdgeInsets.all(1),
                            decoration: BoxDecoration(
                              color: scheme.surfaceContainerLow,
                              border: Border.all(color: scheme.outlineVariant),
                            ),
                            alignment: Alignment.center,
                            child: p.endAt(c) == 0
                                ? null
                                : Container(
                                    width: _cell * .7,
                                    height: _cell * .7,
                                    decoration: BoxDecoration(
                                      color:
                                          _pairColours[(p.endAt(c) - 1) %
                                              _pairColours.length],
                                      shape: BoxShape.circle,
                                    ),
                                    alignment: Alignment.center,
                                    child: Text(
                                      '${p.endAt(c)}',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                  ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _PathPainter extends CustomPainter {
  _PathPainter(this.run, this.cell);

  final NumberLinkRun run;
  final double cell;

  @override
  void paint(Canvas canvas, Size size) {
    final n = run.puzzle.size;
    Offset centre(int c) => Offset((c % n + .5) * cell, (c ~/ n + .5) * cell);
    for (final MapEntry(key: pair, value: path) in run.paths.entries) {
      if (path.length < 2) continue;
      final line = Path()..moveTo(centre(path.first).dx, centre(path.first).dy);
      for (final c in path.skip(1)) {
        line.lineTo(centre(c).dx, centre(c).dy);
      }
      final colour = _pairColours[(pair - 1) % _pairColours.length];
      // A glowing tube: soft halo, the wire itself, then a bright core.
      canvas.drawPath(
        line,
        Paint()
          ..color = colour.withValues(alpha: .35)
          ..style = PaintingStyle.stroke
          ..strokeWidth = cell * .5
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
      );
      canvas.drawPath(
        line,
        Paint()
          ..color = colour.withValues(alpha: .9)
          ..style = PaintingStyle.stroke
          ..strokeWidth = cell * .32
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
      canvas.drawPath(
        line,
        Paint()
          ..color = Colors.white.withValues(alpha: .45)
          ..style = PaintingStyle.stroke
          ..strokeWidth = cell * .08
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
    }
  }

  @override
  bool shouldRepaint(_PathPainter old) => true;
}
