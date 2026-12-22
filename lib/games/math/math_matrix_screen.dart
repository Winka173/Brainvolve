import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import '../framework/buffered_round_input.dart';
import '../framework/play/play.dart';
import 'math_matrix_rules.dart';
import 'math_matrix_session.dart';

class MathMatrixScreen extends StatelessWidget {
  const MathMatrixScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final MathMatrixStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      MathMatrixRun,
      MathMatrixSession,
      MathMatrixConflict
    >(
      initialSeed: initialSeed,
      title: copy.mathMatrixTitle,
      introduction: copy.mathMatrixIntro,
      resultTitle: copy.mathMatrixResult,
      resultSummary: (copy, run) => copy.mathMatrixSummary(
        run.wins,
        run.roundCount,
        run.rightCells,
        run.scoredCells,
      ),
      tierDescription: (index) {
        final tier = MathMatrixTier.values[index];
        return copy.mathMatrixScope(tier.rounds, tier.size, tier.holes);
      },
      practice: () => MathMatrixRun(MathMatrixDeck.practice()),
      playRound: _play,
      actions: (
        active: store.activeMathMatrix,
        latest: store.latestMathMatrix,
        start: (seed, tier) => store.startMathMatrix(
          seed: seed,
          tier: MathMatrixTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveMathMatrix(session, action, activeMs: elapsed),
        saveTime: store.saveMathMatrixTime,
        discard: store.discardMathMatrix,
      ),
    );
  }
}

PlayRound _play(
  BuildContext context,
  MathMatrixRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final panel = run.panel;
  final size = panel.size;
  final review = run.reviewing;
  final prompt = PlayAsk(copy.mathMatrixPrompt, note: copy.mathMatrixRule);
  final wrongCells = [
    for (final cell in panel.holes)
      if (review && run.entered(cell) != panel.solution[cell]) cell,
  ];
  VoidCallback? press(String action) =>
      act != null && run.canApply(action) ? () => act(action) : null;
  return PlayRound(
    ask: run.correct ? PlayAsk(copy.mathMatrixCorrect) : prompt,
    asks: [prompt, PlayAsk(copy.mathMatrixCorrect)],
    minBoard: 162 + PlayCells.least(size) + (panel.tier.diagonals ? 60 : 0),
    hold: 1500,
    action: FilledButton(
      onPressed: press(MathMatrixRun.checkAction),
      child: Text(copy.mathMatrixCheck, textAlign: TextAlign.center),
    ),
    board: BufferedRoundInput(
      run: run,
      send: act,
      builder: (context, queue) {
        PadKey key(
          String action, {
          String? text,
          IconData? icon,
          String? label,
        }) => PadKey(
          text: text,
          icon: icon,
          label: label,
          face: icon == null ? null : PlayTone.plain,
          onTap: !review && run.canApply(action) ? () => queue(action) : null,
        );
        bool typed(LogicalKeyboardKey key) {
          final label = key.keyLabel;
          final action = switch (key) {
            LogicalKeyboardKey.backspace => MathMatrixRun.eraseAction,
            LogicalKeyboardKey.delete => MathMatrixRun.clearAction,
            LogicalKeyboardKey.enter ||
            LogicalKeyboardKey.numpadEnter => MathMatrixRun.checkAction,
            LogicalKeyboardKey.minus || LogicalKeyboardKey.numpadSubtract =>
              panel.tier.diagonals ? MathMatrixRun.signAction : null,
            _ =>
              RegExp(r'^(Numpad )?[0-9]$').hasMatch(label)
                  ? label.substring(label.length - 1)
                  : null,
          };
          if (action == null || review) return false;
          queue(action);
          return true;
        }

        final grid = PlayCells(
          rows: size,
          columns: size,
          autofocus: true,
          onKey: typed,
          selected: review ? null : run.active,
          solved: run.correct,
          verdict: review && !run.correct
              ? (i) => panel.holes.contains(i)
                    ? run.entered(i) == panel.solution[i]
                    : null
              : null,
          top: [for (var c = 0; c < size; c++) _number(panel.columnTotal(c))],
          right: [for (var r = 0; r < size; r++) _number(panel.rowTotal(r))],
          clueLabel: (side, i) => side == CellSide.top
              ? copy.mathMatrixColumnSum(i + 1, _number(panel.columnTotal(i)))
              : copy.mathMatrixRowSum(i + 1, _number(panel.rowTotal(i))),
          enabled: panel.holes.contains,
          onTap: review || act == null
              ? null
              : (i) {
                  if (i != run.active) queue(MathMatrixRun.cellAction(i));
                },
          label: (i) => copy.mathMatrixCell(
            i ~/ size + 1,
            i % size + 1,
            switch (panel.holes.contains(i)
                ? run.entered(i)
                : panel.solution[i]) {
              null => copy.mathMatrixBlank,
              final value => _number(value),
            },
          ),
          cell: (i) {
            if (!panel.holes.contains(i)) {
              return PlayCell.given(
                content: (ink) =>
                    CellText(_number(panel.solution[i]), ink, size: .5),
              );
            }
            final value = run.entered(i);
            return PlayCell(
              content: (ink) => CellText(
                value == null ? '?' : _number(value),
                value == null ? ink.withValues(alpha: .55) : ink,
                size: .5,
              ),
            );
          },
        );
        if (review && !run.correct) {
          return Column(
            spacing: 12,
            children: [
              Expanded(child: grid),
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 170),
                child: SingleChildScrollView(
                  child: PlayLines([
                    for (final cell in wrongCells)
                      copy.mathMatrixCorrection(
                        cell ~/ size + 1,
                        cell % size + 1,
                        _number(run.entered(cell)!),
                        _number(panel.solution[cell]),
                      ),
                  ]),
                ),
              ),
            ],
          );
        }
        final digits = [for (var d = 1; d < 10; d++) key('$d', text: '$d')];
        final last = [
          key('0', text: '0'),
          if (panel.tier.diagonals)
            key(
              MathMatrixRun.signAction,
              text: '±',
              label: copy.missingNumberToggleSign,
            ),
          key(
            MathMatrixRun.eraseAction,
            icon: Icons.backspace_rounded,
            label: copy.missingNumberDelete,
          ),
        ];
        return BoardAndPad(
          board: grid,
          padHeight: 106,
          between: Column(
            children: [
              if (panel.tier.diagonals)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    copy.mathMatrixDiagonals(
                      _number(panel.diagonalTotal(falling: true)),
                      _number(panel.diagonalTotal(falling: false)),
                    ),
                    textAlign: TextAlign.center,
                    style: playText(context, 15),
                  ),
                ),
              BoardNote(
                review
                    ? null
                    : copy.mathMatrixDraft(
                        run.active ~/ size + 1,
                        run.active % size + 1,
                        run.draft.isEmpty
                            ? copy.mathMatrixBlank
                            : run.draft.replaceFirst('-', '−'),
                      ),
                lines: 1,
              ),
            ],
          ),
          pad: (beside) => PlayPad(
            most: 440,
            gap: 6,
            face: PlayTheme.of(context).face(run.round),
            rows: beside
                ? [
                    digits.sublist(0, 3),
                    digits.sublist(3, 6),
                    digits.sublist(6),
                    last,
                  ]
                : [
                    digits.sublist(0, 6),
                    [...digits.sublist(6), ...last],
                  ],
          ),
        );
      },
    ),
  );
}

String _number(int value) => '$value'.replaceFirst('-', '−');
