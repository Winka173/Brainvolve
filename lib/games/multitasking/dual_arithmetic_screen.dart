import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import '../framework/play/play.dart';
import '../framework/timed_choice_board.dart';
import 'dual_arithmetic_rules.dart';
import 'dual_arithmetic_session.dart';

class DualArithmeticScreen extends StatefulWidget {
  const DualArithmeticScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final DualArithmeticStore store;

  @override
  State<DualArithmeticScreen> createState() => _DualArithmeticScreenState();
}

class _DualArithmeticScreenState extends State<DualArithmeticScreen> {
  var _mode = TimedChoiceMode.untimed;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final store = widget.store;
    return ChoiceTrainingScreen<
      DualArithmeticRun,
      DualArithmeticSession,
      DualArithmeticConflict
    >(
      initialSeed: widget.initialSeed,
      title: copy.dualArithmeticTitle,
      introduction: copy.dualArithmeticIntro,
      resultTitle: copy.dualArithmeticResult,
      resultSummary: (copy, run) => copy.colorRushSummary(
        run.correctCount,
        run.questionCount,
        run.wrong,
        run.timeouts,
      ),
      tierDescription: (index) {
        final tier = DualArithmeticTier.values[index];
        return copy.dualArithmeticScope(
          tier.blocks,
          tier.items,
          tier.interleave
              ? copy.dualArithmeticMixed
              : copy.dualArithmeticAlternate,
          tier.windowMs / 1000,
        );
      },
      setupExtra: (context, locked) => TimedChoicePace(
        mode: _mode,
        locked: locked,
        onChanged: (mode) => setState(() => _mode = mode),
      ),
      practice: () => DualArithmeticRun(
        DualArithmeticDeck.practice(),
        TimedChoiceMode.untimed,
      ),
      playRound: (context, run, act) => streamRound<ArithmeticItem>(
        context,
        run,
        act,
        title: (item) =>
            copy.dualArithmeticStarts(item.starts.$1, item.starts.$2),
        StreamArt(
          cue: (context, item) => _Step(item),
          describe: (item) => copy.dualArithmeticItem(
            streamName(item.stream),
            signed(item.change),
          ),
          option: (item, i) =>
              (look, ink) =>
                  PieceText('${item.choices[i]}', color: ink, size: 48),
          optionLabel: (item, i) =>
              copy.colorRushOption(i + 1, '${item.choices[i]}'),
        ),
      ),
      itemMarks: (run) => streamMarks(run.responses),
      advanceLabel: (copy, _) => copy.timedChoiceNext,
      showRoundProgress: false,
      actions: (
        active: store.activeDualArithmetic,
        latest: store.latestDualArithmetic,
        start: (seed, tier) => store.startDualArithmetic(
          seed: seed,
          tier: DualArithmeticTier.values[tier],
          mode: _mode,
        ),
        save: (session, action, elapsed) =>
            store.saveDualArithmetic(session, action, activeMs: elapsed),
        saveTime: store.saveDualArithmeticTime,
        discard: store.discardDualArithmetic,
      ),
    );
  }
}

String streamName(int stream) => stream == 0 ? 'A' : 'B';
String signed(int change) => change > 0 ? '+$change' : '$change';

/// The change on a piece, under the letter of its total. A sits in a circle
/// and B in a square, so the two never rest on colour.
class _Step extends StatelessWidget {
  const _Step(this.item);

  final ArithmeticItem item;

  @override
  Widget build(BuildContext context) => CuePiece(
    child: Row(
      textDirection: TextDirection.ltr,
      children: [
        Expanded(
          flex: 4,
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: CueRing(
              round: item.stream == 0,
              child: PieceText(
                streamName(item.stream),
                color: PlayTone.onFace,
                size: 48,
              ),
            ),
          ),
        ),
        Expanded(
          flex: 5,
          child: PieceText(
            signed(item.change),
            color: PlayTone.onFace,
            size: 72,
            direction: TextDirection.ltr,
          ),
        ),
      ],
    ),
  );
}
