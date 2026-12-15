import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/answer_feedback.dart';
import '../framework/choice_training_screen.dart';
import 'no_repeat_rules.dart';
import 'no_repeat_session.dart';

const _treasures = [
  Icons.diamond_rounded,
  Icons.star_rounded,
  Icons.favorite_rounded,
  Icons.anchor_rounded,
  Icons.cake_rounded,
  Icons.key_rounded,
  Icons.music_note_rounded,
  Icons.local_florist_rounded,
];

const _colours = [
  Color(0xff0ea5e9),
  Color(0xfff59e0b),
  Color(0xffef4444),
  Color(0xff6366f1),
  Color(0xffec4899),
  Color(0xff84cc16),
  Color(0xff8b5cf6),
  Color(0xff14b8a6),
];

class NoRepeatScreen extends StatelessWidget {
  const NoRepeatScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final NoRepeatStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<NoRepeatRun, NoRepeatSession, NoRepeatConflict>(
      initialSeed: initialSeed,
      title: copy.noRepeatTitle,
      introduction: copy.noRepeatIntro,
      resultTitle: copy.noRepeatResult,
      resultSummary: (copy, run) =>
          copy.choiceCorrectCount(run.totalRight, run.roundCount),
      tierDescription: (index) =>
          copy.noRepeatScope(NoRepeatTier.values[index].items),
      practice: () => NoRepeatRun(NoRepeatDeck.practice()),
      buildBoard: _board,
      actions: (
        active: store.activeNoRepeat,
        latest: store.latestNoRepeat,
        start: (seed, tier) =>
            store.startNoRepeat(seed: seed, tier: NoRepeatTier.values[tier]),
        save: (session, action, elapsed) =>
            store.saveNoRepeat(session, action, activeMs: elapsed),
        saveTime: store.saveNoRepeatTime,
        discard: store.discardNoRepeat,
      ),
    );
  }
}

List<Widget> _board(
  BuildContext context,
  NoRepeatRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final names = copy.noRepeatTreasures.split('|');
  final input = run.reviewing ? null : act;
  return [
    Semantics(
      liveRegion: true,
      child: ChoiceHeading(
        run.reviewing
            ? (run.correct ? copy.noRepeatRight : copy.noRepeatWrong)
            : copy.noRepeatPrompt(run.round + 1, run.roundCount),
      ),
    ),
    const SizedBox(height: 12),
    Wrap(
      alignment: WrapAlignment.center,
      spacing: 10,
      runSpacing: 10,
      children: [
        for (final (slot, item) in run.layout.indexed)
          ChoiceMark(
            reviewing: run.reviewing,
            answer: run.reviewing && slot == run.pickedSlot && run.correct,
            chosen: slot == run.pickedSlot,
            child: Semantics(
              button: true,
              label: names[item],
              excludeSemantics: true,
              onTap: input == null ? null : () => input('$slot'),
              child: Material(
                color: _colours[item].withValues(alpha: .15),
                borderRadius: BorderRadius.circular(16),
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: input == null ? null : () => input('$slot'),
                  child: SizedBox.square(
                    dimension: 76,
                    child: Icon(
                      _treasures[item],
                      size: 40,
                      color: _colours[item],
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    ),
  ];
}
