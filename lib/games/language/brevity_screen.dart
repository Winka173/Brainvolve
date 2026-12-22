import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/play/play.dart';
import '../framework/choice_training_screen.dart';
import 'brevity_rules.dart';
import 'word_answer_round.dart';
import 'brevity_session.dart';
import 'language_choice.dart';

class BrevityScreen extends StatelessWidget {
  const BrevityScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final BrevityStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final language = languageForLocale(
      Localizations.localeOf(context),
      BrevityDeck.languages,
    );
    return ChoiceTrainingScreen<BrevityRun, BrevitySession, BrevityConflict>(
      initialSeed: initialSeed,
      title: copy.brevityTitle,
      introduction: copy.brevityIntro,
      resultTitle: copy.brevityResult,
      resultSummary: (copy, run) =>
          copy.choiceCorrectCount(run.totalCorrect, run.roundCount),
      tierDescription: (index) =>
          copy.brevityScope(BrevityTier.values[index].rounds),
      practice: () => BrevityRun(BrevityDeck.practice(language)),
      setupExtra: contentReviewNote,
      playRound: _play,
      actions: (
        active: store.activeBrevity,
        latest: store.latestBrevity,
        start: (seed, tier) => store.startBrevity(
          seed: seed,
          tier: BrevityTier.values[tier],
          language: language,
        ),
        save: (session, action, elapsed) =>
            store.saveBrevity(session, action, activeMs: elapsed),
        saveTime: store.saveBrevityTime,
        discard: store.discardBrevity,
      ),
    );
  }
}

PlayRound _play(
  BuildContext context,
  BrevityRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);

  final item = run.item;
  final review = run.reviewing;
  final trimmed = copy.brevityTrimmed(item.trimmed);
  final brief = PlayAsk.tight(context);
  final ask = PlayAsk(copy.brevityPrompt, brief: brief);
  final wrong = PlayAsk(copy.brevityWrong, note: trimmed, brief: brief);
  final right = PlayAsk(copy.brevityRight, note: trimmed, brief: brief);
  return PlayRound(
    ask: !review
        ? ask
        : run.correct
        ? right
        : wrong,
    asks: [ask, if (review) wrong],
    said: review
        ? '${run.correct ? copy.brevityRight : copy.brevityWrong} $trimmed'
        : null,
    // The shorter sentence is worth reading.
    hold: 2000,
    minBoard: 70.0 * (item.words.length / 2.4).ceil() + 20,
    board: PlayFlow(
      texts: item.words,
      size: 34,
      height: 62,
      rtl: Directionality.of(context) == TextDirection.rtl,
      builder: (context, i, font) => PlayPiece(
        order: i,
        look: gradedLook(
          i,
          answer: item.extra,
          chosen: run.picked,
          graded: review,
        ),
        face: PlayTheme.of(context).face(run.round),
        settles: i == run.picked,
        label: copy.brevityWord(i + 1, item.words[i]),
        onTap: act != null && run.canApply(BrevityRun.wordAction(i))
            ? () => act(BrevityRun.wordAction(i))
            : null,
        content: (look, ink) => Stack(
          alignment: Alignment.center,
          fit: StackFit.expand,
          children: [
            PieceText(
              item.words[i],
              color: ink,
              size: font,
              pad: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
            ),
            if (review && i == item.extra)
              Center(
                child: ColoredBox(
                  color: ink,
                  child: const SizedBox(width: double.infinity, height: 3),
                ),
              ),
          ],
        ),
      ),
    ),
  );
}
