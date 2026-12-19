import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import 'word_grid_rules.dart';
import 'word_grid_session.dart';
import 'language_choice.dart';

class WordGridScreen extends StatelessWidget {
  const WordGridScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final WordGridStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final language = languageForLocale(
      Localizations.localeOf(context),
      WordGridDeck.languages,
    );
    return ChoiceTrainingScreen<WordGridRun, WordGridSession, WordGridConflict>(
      initialSeed: initialSeed,
      title: copy.wordGridTitle,
      introduction: copy.wordGridIntro,
      resultTitle: copy.wordGridResult,
      resultSummary: (copy, run) => copy.wordGridResultSummary(run.foundTotal),
      tierDescription: (index) {
        final tier = WordGridTier.values[index];
        return copy.wordGridScope(
          tier.rounds,
          tier.side,
          tier.goal,
          tier.minimum(language),
        );
      },
      practice: () =>
          WordGridRun(WordGridDeck.practice(language), WordGridTier.starter),
      buildBoard: _board,
      actions: (
        active: store.activeWordGrid,
        latest: store.latestWordGrid,
        start: (seed, tier) => store.startWordGrid(
          seed: seed,
          tier: WordGridTier.values[tier],
          language: language,
        ),
        save: (session, action, elapsed) =>
            store.saveWordGrid(session, action, activeMs: elapsed),
        saveTime: store.saveWordGridTime,
        discard: store.discardWordGrid,
      ),
    );
  }
}

List<Widget> _board(
  BuildContext context,
  WordGridRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final board = run.board;
  final pending = run.pending;
  final word = pending.map((i) => board.letters[i]).join();
  final found = run.found.toList()..sort();
  final feedback = switch (run.lastTrace) {
    null => null,
    WordGridTrace.accepted => copy.wordGridAccepted,
    WordGridTrace.tooShort => copy.wordGridTooShort(
      run.tier.minimum(run.deck.language),
    ),
    WordGridTrace.repeated => copy.wordGridRepeated,
    WordGridTrace.unknown => copy.wordGridUnknown,
    WordGridTrace.invalid => copy.wordGridInvalid,
  };
  return [
    ChoiceHeading(copy.wordGridFound(found.length, run.tier.goal)),
    Text(
      copy.wordGridHidden(
        run.board.words.length,
        run.tier.minimum(run.deck.language),
      ),
      style: Theme.of(context).textTheme.bodySmall?.copyWith(
        color: Theme.of(context).colorScheme.outline,
      ),
    ),
    const SizedBox(height: 8),
    Semantics(
      liveRegion: true,
      child: Text(
        pending.isEmpty
            ? (feedback ?? copy.wordGridEmpty)
            : copy.wordGridTrace(word.toUpperCase()),
      ),
    ),
    const SizedBox(height: 12),
    _LetterGrid(run: run, act: run.reviewing ? null : act),
    const SizedBox(height: 12),
    if (!run.reviewing) ...[
      FilledButton(
        onPressed: act != null && run.canApply(WordGridRun.submitAction)
            ? () => act(WordGridRun.submitAction)
            : null,
        child: Text(copy.wordGridCheck),
      ),
      TextButton(
        onPressed: act != null && run.canApply(WordGridRun.clearAction)
            ? () => act(WordGridRun.clearAction)
            : null,
        child: Text(copy.wordGridClear),
      ),
      OutlinedButton(
        onPressed: act != null && run.canApply(WordGridRun.finishAction)
            ? () => act(WordGridRun.finishAction)
            : null,
        child: Text(copy.wordGridFinish),
      ),
    ],
    if (found.isNotEmpty) ...[
      const SizedBox(height: 12),
      Text(copy.wordGridList(found.map((w) => w.toUpperCase()).join(' · '))),
    ],
    if (run.reviewing) ...[
      const SizedBox(height: 8),
      Text(
        copy.wordGridMissed(
          (board.words.difference(run.found).toList()..sort())
              .take(8)
              .map((w) => w.toUpperCase())
              .join(' · '),
        ),
      ),
    ],
  ];
}

/// The letter grid. Tap letters one by one, or drag through them; lifting
/// the finger after a drag checks the word.
class _LetterGrid extends StatefulWidget {
  const _LetterGrid({required this.run, required this.act});

  final WordGridRun run;
  final ValueChanged<String>? act;

  @override
  State<_LetterGrid> createState() => _LetterGridState();
}

class _LetterGridState extends State<_LetterGrid> {
  var _dragging = false;
  var _dragCells = 0;
  double _cellSize = 0;

  int? _cellAt(Offset local) {
    final side = widget.run.board.side;
    if (_cellSize == 0) return null;
    final col = (local.dx / _cellSize).floor();
    final row = (local.dy / _cellSize).floor();
    if (col < 0 || row < 0 || col >= side || row >= side) return null;
    // Only count the inner part of a cell, so diagonals are easy to drag.
    final centre = Offset((col + .5) * _cellSize, (row + .5) * _cellSize);
    if ((local - centre).distance > _cellSize * .42) return null;
    return row * side + col;
  }

  void _visit(Offset local) {
    final act = widget.act;
    final cell = _cellAt(local);
    if (act == null || cell == null) return;
    final action = WordGridRun.cellAction(cell);
    if (widget.run.canApply(action)) {
      _dragCells++;
      act(action);
    }
  }

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final run = widget.run;
    final board = run.board;
    final pending = run.pending;
    final act = widget.act;
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.maxWidth.clamp(0.0, 360.0);
        _cellSize = size / board.side;
        return Center(
          child: Semantics(
            container: true,
            label: copy.wordGridBoard(board.side),
            child: Listener(
              onPointerDown: (event) {
                _dragging = true;
                _dragCells = 0;
                _visit(event.localPosition);
              },
              onPointerMove: (event) {
                if (_dragging) _visit(event.localPosition);
              },
              onPointerUp: (_) {
                _dragging = false;
                // Only a drag through several letters checks on release;
                // single taps keep building the word.
                if (act != null &&
                    _dragCells > 1 &&
                    run.canApply(WordGridRun.submitAction)) {
                  act(WordGridRun.submitAction);
                }
              },
              child: SizedBox.square(
                dimension: size,
                child: CustomPaint(
                  painter: _TracePainter(
                    pending: pending,
                    side: board.side,
                    colour: theme.colorScheme.primary.withValues(alpha: .35),
                  ),
                  child: GridView.count(
                    crossAxisCount: board.side,
                    physics: const NeverScrollableScrollPhysics(),
                    padding: EdgeInsets.zero,
                    children: [
                      for (final (cell, letter) in board.letters.indexed)
                        _tile(
                          context,
                          letter,
                          copy.wordGridCell(
                            cell ~/ board.side + 1,
                            cell % board.side + 1,
                            letter.toUpperCase(),
                          ),
                          order: pending.indexOf(cell),
                          onTap:
                              act != null &&
                                  run.canApply(WordGridRun.cellAction(cell))
                              ? () => act(WordGridRun.cellAction(cell))
                              : null,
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

  Widget _tile(
    BuildContext context,
    String letter,
    String label, {
    required int order,
    required VoidCallback? onTap,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final picked = order >= 0;
    return Semantics(
      button: true,
      selected: picked,
      label: label,
      onTap: onTap,
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: AnimatedScale(
          scale: picked ? 1.08 : 1,
          duration: const Duration(milliseconds: 140),
          curve: Curves.easeOutBack,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: picked ? scheme.primary : scheme.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: scheme.outlineVariant),
            ),
            child: Center(
              child: FittedBox(
                child: Padding(
                  padding: const EdgeInsets.all(6),
                  child: Text(
                    letter.toUpperCase(),
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: picked ? scheme.onPrimary : scheme.onSurface,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TracePainter extends CustomPainter {
  _TracePainter({
    required this.pending,
    required this.side,
    required this.colour,
  });

  final List<int> pending;
  final int side;
  final Color colour;

  @override
  void paint(Canvas canvas, Size size) {
    if (pending.length < 2) return;
    final cell = size.width / side;
    Offset centre(int i) =>
        Offset((i % side + .5) * cell, (i ~/ side + .5) * cell);
    final path = Path()
      ..moveTo(centre(pending.first).dx, centre(pending.first).dy);
    for (final i in pending.skip(1)) {
      path.lineTo(centre(i).dx, centre(i).dy);
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = colour
        ..style = PaintingStyle.stroke
        ..strokeWidth = cell * .28
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_TracePainter old) =>
      old.pending.length != pending.length || old.colour != colour;
}
