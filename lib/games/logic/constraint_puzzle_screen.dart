import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/buffered_round_input.dart';
import '../framework/play/play.dart';
import '../framework/choice_training_screen.dart';
import 'constraint_puzzle_rules.dart';
import 'constraint_puzzle_session.dart';

class ConstraintPuzzleScreen extends StatelessWidget {
  const ConstraintPuzzleScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final ConstraintPuzzleStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      ConstraintPuzzleRun,
      ConstraintPuzzleSession,
      ConstraintPuzzleConflict
    >(
      initialSeed: initialSeed,
      title: copy.constraintPuzzleTitle,
      introduction: copy.constraintPuzzleIntro,
      resultTitle: copy.constraintPuzzleResult,
      resultSummary: (copy, run) =>
          copy.constraintPuzzleGrade(run.hits, run.opportunities),
      tierDescription: (index) {
        final tier = ConstraintPuzzleTier.values[index];
        return copy.constraintPuzzleScope(tier.rounds, tier.items);
      },
      practice: () =>
          ConstraintPuzzleRun(const ConstraintPuzzleDeck.practice()),
      playRound: _play,
      actions: (
        active: store.activeConstraintPuzzle,
        latest: store.latestConstraintPuzzle,
        start: (seed, tier) => store.startConstraintPuzzle(
          seed: seed,
          tier: ConstraintPuzzleTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveConstraintPuzzle(session, action, activeMs: elapsed),
        saveTime: store.saveConstraintPuzzleTime,
        discard: store.discardConstraintPuzzle,
      ),
    );
  }
}

PlayRound _play(
  BuildContext context,
  ConstraintPuzzleRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final puzzle = run.puzzle;
  final count = puzzle.positions.length;
  final review = run.reviewing;
  final tight = PlayAsk.tight(context);
  final clues = tight
      ? 230.0
      : 24.0 +
            puzzle.clues.length *
                (MediaQuery.sizeOf(context).width < 400 ? 44 : 26);
  final ask = PlayAsk(
    copy.constraintPuzzleArrange,
    note: copy.constraintPuzzleHelp,
    brief: tight,
  );
  final solution = [
    for (var slot = 0; slot < count; slot++)
      _name(puzzle.positions.indexOf(slot)),
  ].join(' ');
  final wrong = PlayAsk(
    copy.constraintPuzzleGrade(run.roundHits, count),
    note: '${copy.constraintPuzzleSolution}: $solution',
    brief: tight,
  );
  return PlayRound(
    ask: review && !run.correct ? wrong : ask,
    asks: [ask, if (review) wrong],
    said: review ? wrong.title : null,
    minBoard: clues + 210,
    action: FilledButton(
      onPressed: act != null && run.canApply(ConstraintPuzzleRun.gradeAction)
          ? () => act(ConstraintPuzzleRun.gradeAction)
          : null,
      child: Text(copy.constraintPuzzleCheck, textAlign: TextAlign.center),
    ),
    board: BufferedRoundInput(
      run: run,
      send: act,
      builder: (context, queue) => Column(
        spacing: 14,
        children: [
          ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: PlayFrame.sideways(context) ? 110 : clues,
            ),
            child: SingleChildScrollView(
              child: PlayLines(
                [for (final clue in puzzle.clues) _description(copy, clue)],
                labels: review
                    ? [
                        for (final clue in puzzle.clues)
                          clue.matches([
                                for (var item = 0; item < count; item++)
                                  run.placed[item]!,
                              ])
                              ? copy.constraintPuzzleSatisfied(
                                  _description(copy, clue),
                                )
                              : copy.constraintPuzzleViolated(
                                  _description(copy, clue),
                                ),
                      ]
                    : null,
                marks: review
                    ? [
                        for (final clue in puzzle.clues)
                          clue.matches([
                            for (var item = 0; item < count; item++)
                              run.placed[item]!,
                          ]),
                      ]
                    : null,
              ),
            ),
          ),
          Expanded(
            child: _Arrangement(
              key: ValueKey(run.round),
              run: run,
              queue: review ? null : queue,
            ),
          ),
        ],
      ),
    ),
  );
}

/// A tap sends a piece to the first free place; a tap on a placed piece picks
/// it up for another place. Dragging does both at once.
class _Arrangement extends StatefulWidget {
  const _Arrangement({super.key, required this.run, required this.queue});

  final ConstraintPuzzleRun run;
  final ValueChanged<String>? queue;

  @override
  State<_Arrangement> createState() => _ArrangementState();
}

class _ArrangementState extends State<_Arrangement> {
  int? _held;

  void _place(int item, int slot) =>
      widget.queue!(ConstraintPuzzleRun.place(item, slot));

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final run = widget.run;
    final count = run.puzzle.positions.length;
    final placed = run.placed;
    final at = List<int?>.filled(count, null);
    for (final entry in placed.entries) {
      at[entry.value] = entry.key;
    }
    final held = _held;
    final live = widget.queue != null;
    return PlaySlots(
      rows: [count],
      columns: count > 4 ? 3 : null,
      at: at,
      size: 44,
      share: .42,
      boardLabel: copy.constraintPuzzleProgress(placed.length, count),
      active: live && held != null ? placed[held] : null,
      look: live
          ? null
          : (slot) => run.puzzle.positions[at[slot]!] == slot
                ? PieceLook.right
                : PieceLook.wrong,
      slotHint: (slot) => '${slot + 1}',
      slotLabel: (slot) => copy.constraintPuzzleEmpty(slot + 1),
      onPiece: live
          ? (item) {
              setState(() => _held = null);
              final free = at.indexOf(null);
              if (free >= 0) _place(item, free);
            }
          : null,
      onSlot: live
          ? (slot) {
              final here = at[slot];
              if (held == null) {
                if (here != null) setState(() => _held = here);
                return;
              }
              setState(() => _held = null);
              if (here != held) _place(held, slot);
            }
          : null,
      onDrop: (item, slot) {
        setState(() => _held = null);
        if (slot != null) _place(item, slot);
      },
      pieces: [
        for (var item = 0; item < count; item++)
          SlotPiece(
            text: _name(item),
            label: copy.constraintPuzzleTile(_name(item)),
            placedLabel: copy.constraintPuzzleOccupied(
              (placed[item] ?? 0) + 1,
              _name(item),
            ),
            face: PlayTone.letter(item),
          ),
      ],
    );
  }
}

String _name(int item) => String.fromCharCode(65 + item);

String _description(AppLocalizations copy, PlacementClue clue) {
  final a = _name(clue.first);
  final b = clue.second == null ? '' : _name(clue.second!);
  final c = clue.third == null ? '' : _name(clue.third!);
  return switch (clue.kind) {
    PlacementClueKind.earlier => copy.constraintPuzzleEarlier(a, b),
    PlacementClueKind.justBefore => copy.constraintPuzzleJustBefore(a, b),
    PlacementClueKind.beside => copy.constraintPuzzleBeside(a, b),
    PlacementClueKind.apart => copy.constraintPuzzleApart(a, b),
    PlacementClueKind.between => copy.constraintPuzzleBetween(a, b, c),
    PlacementClueKind.edge => copy.constraintPuzzleEdge(a),
  };
}
