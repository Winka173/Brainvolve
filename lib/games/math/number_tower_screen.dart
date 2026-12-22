import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import '../framework/play/play.dart';
import '../problem_solving/machine_round.dart';
import 'number_tower_rules.dart';
import 'number_tower_session.dart';

class NumberTowerScreen extends StatelessWidget {
  const NumberTowerScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final NumberTowerStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      NumberTowerRun,
      NumberTowerSession,
      NumberTowerConflict
    >(
      initialSeed: initialSeed,
      title: copy.numberTowerTitle,
      introduction: copy.numberTowerIntro,
      resultTitle: copy.numberTowerResult,
      resultSummary: (copy, run) => copy.numberTowerSummary(
        run.wins,
        run.roundCount,
        run.rightCells,
        run.scoredCells,
      ),
      tierDescription: (index) {
        final tier = NumberTowerTier.values[index];
        return copy.numberTowerScope(tier.rounds, tier.height, tier.holes);
      },
      practice: () => NumberTowerRun(NumberTowerDeck.practice()),
      playRound: _play,
      actions: (
        active: store.activeNumberTower,
        latest: store.latestNumberTower,
        start: (seed, tier) => store.startNumberTower(
          seed: seed,
          tier: NumberTowerTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveNumberTower(session, action, activeMs: elapsed),
        saveTime: store.saveNumberTowerTime,
        discard: store.discardNumberTower,
      ),
    );
  }
}

PlayRound _play(
  BuildContext context,
  NumberTowerRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final panel = run.panel;
  final filled = run.filled;
  final across = panel.tiles.length <= 4 ? panel.tiles.length : 4;
  final rows = (panel.tiles.length / across).ceil();
  return machineRound(
    context,
    run: run,
    act: act,
    prompt: copy.numberTowerPrompt,
    solved: copy.numberTowerCorrect,
    failed: copy.numberTowerPrompt,
    note: copy.numberTowerRule,
    check: (copy.numberTowerCheck, NumberTowerRun.checkAction),
    quiet: [(copy.numberTowerClear, NumberTowerRun.clearAction)],
    minBoard: panel.tier.height * 44 + rows * 53 + 12,
    board: (send, press) => BoardAndPad(
      padHeight: rows * 55,
      pad: (_) => PlayPad(
        size: 24,
        most: 460,
        rows: [
          for (var at = 0; at < panel.tiles.length; at += across)
            [
              for (var i = at; i < at + across && i < panel.tiles.length; i++)
                () {
                  final value = _number(panel.tiles[i]);
                  final label = copy.numberTowerTile(i + 1, value);
                  final placed = filled.containsValue(i);
                  return PadKey(
                    text: value,
                    label: placed ? copy.numberTowerPlaced(label) : label,
                    face: placed ? PlayCell.fixed : null,
                    tapKey: actionKey(NumberTowerRun.tileAction(i)),
                    onTap: press(NumberTowerRun.tileAction(i)),
                  );
                }(),
            ],
        ],
      ),
      board: _Tower(run: run, press: press),
    ),
  );
}

/// Blocks on each other's shoulders: given ones lie flat, the places to fill
/// are raised, and the one that takes the next number is lit.
class _Tower extends StatelessWidget {
  const _Tower({required this.run, required this.press});

  final NumberTowerRun run;
  final MachinePress press;

  @override
  Widget build(BuildContext context) {
    final height = run.panel.tier.height;
    return LayoutBuilder(
      builder: (context, box) {
        final width = math.min(box.maxWidth, height * 128.0);
        final low = (box.maxHeight / width).clamp(.4, .8);
        return PlayScene(
          tray: false,
          pad: 0,
          most: width,
          aspect: 1 / low,
          layers: (size) {
            final w = size.width / height, h = size.height / height;
            return [
              for (var row = 0; row < height; row++)
                for (var column = 0; column <= row; column++)
                  Positioned.fromRect(
                    rect: Rect.fromLTWH(
                      size.width / 2 + (column - (row + 1) / 2) * w,
                      row * h,
                      w,
                      h,
                    ).deflate(3),
                    child: _Block(
                      run: run,
                      row: row,
                      column: column,
                      onTap: press(
                        NumberTowerRun.cellAction(towerCell(row, column)),
                      ),
                    ),
                  ),
            ];
          },
        );
      },
    );
  }
}

class _Block extends StatelessWidget {
  const _Block({
    required this.run,
    required this.row,
    required this.column,
    required this.onTap,
  });

  final NumberTowerRun run;
  final int row, column;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final cell = towerCell(row, column);
    final expected = run.panel.solution[cell];
    final hole = run.panel.holes.contains(cell);
    final value = hole ? run.picked(cell) : expected;
    final label = copy.numberTowerCell(
      row + 1,
      column + 1,
      value == null ? copy.numberTowerBlank : _number(value),
    );
    if (!hole) {
      return Semantics(
        container: true,
        excludeSemantics: true,
        label: label,
        child: SceneSlab(
          flat: true,
          face: PlayCell.fixed,
          child: CellText(_number(expected), PlayTone.onFace, size: .5),
        ),
      );
    }
    final wrong = run.reviewing && value != expected;
    final active = !run.reviewing && run.active == cell;
    return PlayPiece(
      quick: true,
      steady: true,
      face: PlayTone.plain,
      look: wrong
          ? PieceLook.wrong
          : run.reviewing
          ? PieceLook.right
          : active
          ? PieceLook.lit
          : PieceLook.idle,
      selected: active,
      label: wrong
          ? copy.numberTowerCorrection(
              row + 1,
              column + 1,
              _number(value!),
              _number(expected),
            )
          : label,
      tapKey: actionKey(NumberTowerRun.cellAction(cell)),
      onTap: onTap,
      content: (look, ink) => wrong
          // What was put here, struck out, over what belongs here.
          ? Column(
              children: [
                Expanded(
                  flex: 5,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      CellText(_number(value!), ink, size: .86),
                      Container(width: 30, height: 2, color: ink),
                    ],
                  ),
                ),
                Expanded(
                  flex: 6,
                  child: CellText(_number(expected), ink, size: .86),
                ),
              ],
            )
          : CellText(value == null ? '?' : _number(value), ink, size: .52),
    );
  }
}

String _number(int value) => value < 0 ? '−${-value}' : '$value';
