import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/buffered_round_input.dart';
import '../framework/choice_training_screen.dart';
import '../framework/play/play.dart';
import 'number_balance_rules.dart';
import 'number_balance_session.dart';

class NumberBalanceScreen extends StatelessWidget {
  const NumberBalanceScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final NumberBalanceStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      NumberBalanceRun,
      NumberBalanceSession,
      NumberBalanceConflict
    >(
      initialSeed: initialSeed,
      title: copy.numberBalanceTitle,
      introduction: copy.numberBalanceIntro,
      resultTitle: copy.numberBalanceResult,
      resultSummary: (copy, run) =>
          copy.choiceCorrectCount(run.hits, run.roundCount),
      tierDescription: (index) {
        final tier = NumberBalanceTier.values[index];
        return copy.numberBalanceScope(tier.rounds, tier.tiles, tier.factor);
      },
      practice: () => NumberBalanceRun(NumberBalanceDeck.practice()),
      playRound: _play,
      actions: (
        active: store.activeNumberBalance,
        latest: store.latestNumberBalance,
        start: (seed, tier) => store.startNumberBalance(
          seed: seed,
          tier: NumberBalanceTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveNumberBalance(session, action, activeMs: elapsed),
        saveTime: store.saveNumberBalanceTime,
        discard: store.discardNumberBalance,
      ),
    );
  }
}

PlayRound _play(
  BuildContext context,
  NumberBalanceRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final puzzle = run.puzzle;
  final solution = puzzle.solution;
  String side(BalanceSide side) => side == BalanceSide.left
      ? copy.numberBalanceLeft
      : copy.numberBalanceRight;
  PlayAsk choose(BalanceSide at) => PlayAsk(
    copy.numberBalancePrompt,
    note: copy.numberBalancePickSide(side(at)),
  );
  final answer = copy.numberBalanceAnswer(
    puzzle.tiles[solution.left],
    puzzle.tiles[solution.right],
    puzzle.left.valueFor(puzzle.tiles[solution.left]),
  );
  final totals = run.reviewing
      ? copy.numberBalanceTotals(run.leftTotal!, run.rightTotal!)
      : '';
  final review = PlayAsk(totals, note: run.correct ? null : answer);
  final keys = (puzzle.tiles.length + 1 + 3) ~/ 4;
  return PlayRound(
    ask: run.reviewing ? review : choose(run.side),
    asks: [
      choose(BalanceSide.left),
      choose(BalanceSide.right),
      PlayAsk(copy.numberBalanceTotals(88, 88), note: answer),
    ],
    said: run.reviewing
        ? saidVerdict(
            context,
            run.correct,
            run.correct ? totals : '$totals $answer',
          )
        : null,
    minBoard: 170 + keys * 60,
    hold: 1500,
    board: BufferedRoundInput(
      key: ValueKey(run.round),
      run: run,
      send: act,
      builder: (context, queue) {
        ValueChanged<String>? send(String action) =>
            act != null && run.canApply(action) ? queue : null;
        VoidCallback? click(String action) =>
            send(action) == null ? null : () => queue(action);
        return LayoutBuilder(
          builder: (context, box) {
            final wide = PlayFrame.sideways(context);
            final scale = ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 250),
              child: PlayScale(
                tilt: run.reviewing
                    ? (run.rightTotal! - run.leftTotal!).sign.toDouble()
                    : 0,
                hub: !run.reviewing
                    ? '?'
                    : run.correct
                    ? '='
                    : '≠',
                left: _Pan(
                  run: run,
                  side: BalanceSide.left,
                  choose: click(NumberBalanceRun.leftAction),
                ),
                right: _Pan(
                  run: run,
                  side: BalanceSide.right,
                  choose: click(NumberBalanceRun.rightAction),
                ),
              ),
            );
            final pads = [
              for (final (index, value) in puzzle.tiles.indexed)
                PadKey(
                  text: '$value',
                  label: index == run.left
                      ? copy.numberBalanceUsed(value, side(BalanceSide.left))
                      : index == run.right
                      ? copy.numberBalanceUsed(value, side(BalanceSide.right))
                      : copy.numberBalanceTile(value),
                  // A tile on a pan leaves a pale one behind.
                  face: index == run.left || index == run.right
                      ? PlayCell.fixed
                      : null,
                  onTap: click(NumberBalanceRun.tileAction(index)),
                ),
              PadKey(
                icon: Icons.backspace_rounded,
                label: copy.numberBalanceClear,
                face: PlayTone.plain,
                onTap: click(NumberBalanceRun.clearAction),
              ),
            ];
            final pad = SizedBox(
              height: math.min(
                keys * 76,
                wide ? box.maxHeight : box.maxHeight - 160,
              ),
              child: PlayPad(
                most: 480,
                face: PlayTheme.of(context).face(run.round),
                rows: PlayPad.wrap(pads, 400, least: 90),
              ),
            );
            return wide
                ? Row(
                    spacing: 14,
                    children: [
                      Expanded(child: Center(child: scale)),
                      Expanded(child: Center(child: pad)),
                    ],
                  )
                : Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    spacing: 26,
                    children: [
                      Flexible(child: scale),
                      pad,
                    ],
                  );
          },
        );
      },
    ),
    action: FilledButton(
      onPressed: act != null && run.canApply(NumberBalanceRun.checkAction)
          ? () => act(NumberBalanceRun.checkAction)
          : null,
      child: Text(copy.numberBalanceCheck, textAlign: TextAlign.center),
    ),
  );
}

/// One side of the scale: its calculation with the tile on it. The side that
/// takes the next tile is lit.
class _Pan extends StatelessWidget {
  const _Pan({required this.run, required this.side, required this.choose});

  final NumberBalanceRun run;
  final BalanceSide side;
  final VoidCallback? choose;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final left = side == BalanceSide.left;
    final puzzle = run.puzzle;
    final tile = left ? run.left : run.right;
    final value = tile == null ? null : puzzle.tiles[tile];
    final cue = left ? puzzle.left : puzzle.right;
    final active = !run.reviewing && run.side == side;
    final text = _expression(
      cue,
      value?.toString() ?? '?',
    ).replaceAll(' ', '\u00a0');
    final total = left ? run.leftTotal : run.rightTotal;
    return Padding(
      padding: const EdgeInsets.fromLTRB(6, 0, 6, 0),
      child: PlayPiece(
        look: run.reviewing
            ? (run.correct ? PieceLook.right : PieceLook.wrong)
            : active
            ? PieceLook.lit
            : PieceLook.idle,
        face: PlayTone.plain,
        quick: true,
        selected: active,
        label: copy.numberBalancePan(
          left ? copy.numberBalanceLeftSide : copy.numberBalanceRightSide,
          _expression(cue, value?.toString() ?? copy.numberBalanceBlank),
        ),
        onTap: choose,
        content: (look, ink) => PieceText(
          run.reviewing ? '$text\n= $total' : text,
          color: ink,
          size: 32,
          direction: TextDirection.ltr,
        ),
      ),
    );
  }
}

String _expression(BalanceExpression cue, String slot) {
  final operation = cue.coefficient > 0 ? '+' : '−';
  final factor = cue.coefficient.abs();
  return '${cue.base} $operation ${factor == 1 ? '' : '$factor × '}$slot';
}
