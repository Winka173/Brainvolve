import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/buffered_round_input.dart';
import '../framework/play/play.dart';
import '../framework/choice_training_screen.dart';
import 'anagram_rules.dart';
import 'anagram_session.dart';
import 'word_builder_rules.dart';
import 'language_choice.dart';

class AnagramScreen extends StatelessWidget {
  const AnagramScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final AnagramStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final language = languageForLocale(
      Localizations.localeOf(context),
      WordBoard.languages,
    );
    return ChoiceTrainingScreen<AnagramRun, AnagramSession, AnagramConflict>(
      initialSeed: initialSeed,
      title: copy.anagramTitle,
      introduction: copy.anagramIntro,
      resultTitle: copy.anagramResult,
      resultSummary: (copy, run) =>
          copy.choiceCorrectCount(run.totalCorrect, run.roundCount),
      tierDescription: (index) {
        final tier = AnagramTier.values[index];
        final shortest = tier.minimum(language);
        final longest = tier.maximum(language);
        return shortest == longest
            ? copy.anagramScopeSingle(tier.rounds, shortest)
            : copy.anagramScope(tier.rounds, shortest, longest);
      },
      practice: () => AnagramRun(AnagramDeck.practice(language)),
      playRound: _play,
      actions: (
        active: store.activeAnagram,
        latest: store.latestAnagram,
        start: (seed, tier) => store.startAnagram(
          seed: seed,
          tier: AnagramTier.values[tier],
          language: language,
        ),
        save: (session, action, elapsed) =>
            store.saveAnagram(session, action, activeMs: elapsed),
        saveTime: store.saveAnagramTime,
        discard: store.discardAnagram,
      ),
    );
  }
}

PlayRound _play(
  BuildContext context,
  AnagramRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);

  final tiles = run.puzzle.tiles;
  final picked = run.selected;
  final review = run.reviewing;
  final language = switch (run.deck.language) {
    WordLanguage.english => copy.anagramEnglish,
    WordLanguage.vietnamese => copy.anagramVietnamese,
    final other => other.nativeName,
  };
  final answers = copy.anagramAnswers(
    (run.puzzle.answers.toList()..sort()).join(' · ').toUpperCase(),
  );
  final ask = PlayAsk(copy.anagramYourWord, note: language);
  final wrong = PlayAsk(copy.anagramWrong, note: answers);
  return PlayRound(
    ask: review && !run.correct ? wrong : ask,
    asks: [ask, wrong],
    said: !review
        ? null
        : '${run.correct ? copy.anagramRight : copy.anagramWrong} $answers',
    minBoard: tiles.length > 6 ? 270 : 240,
    action: FilledButton(
      onPressed: act != null && run.canApply(AnagramRun.submitAction)
          ? () => act(AnagramRun.submitAction)
          : null,
      child: Text(copy.anagramCheck, textAlign: TextAlign.center),
    ),
    extras: Center(
      child: TextButton(
        onPressed: act != null && run.canApply(AnagramRun.clearAction)
            ? () => act(AnagramRun.clearAction)
            : null,
        child: Text(copy.anagramClear, textAlign: TextAlign.center),
      ),
    ),
    board: BufferedRoundInput(
      run: run,
      send: act,
      builder: (context, queue) => PlaySlots(
        rtl: run.deck.language.script == LanguageScript.arabic,
        boardLabel: picked.isEmpty
            ? copy.anagramEmpty
            : copy.anagramWord(run.word),
        rows: [tiles.length],
        columns: tiles.length <= 6 ? 3 : 4,
        size: 56,
        at: [
          for (var i = 0; i < tiles.length; i++)
            i < picked.length ? picked[i] : null,
        ],
        look: review
            ? (_) => run.correct ? PieceLook.right : PieceLook.wrong
            : null,
        onPiece: review ? null : (i) => queue('$i'),
        pieces: [
          for (final (i, letter) in tiles.indexed)
            SlotPiece(
              text: letter.toUpperCase(),
              label: copy.anagramSelect(i + 1, letter),
              placedLabel: copy.anagramRemove(picked.indexOf(i) + 1, letter),
              face: PlayTone.letter(i),
            ),
        ],
      ),
    ),
  );
}
