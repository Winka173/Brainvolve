import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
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
      buildBoard: _board,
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

List<Widget> _board(
  BuildContext context,
  AnagramRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final theme = Theme.of(context);
  final tiles = run.puzzle.tiles;
  final picked = run.selected;
  final language = switch (run.deck.language) {
    WordLanguage.english => copy.anagramEnglish,
    WordLanguage.vietnamese => copy.anagramVietnamese,
    final other => other.nativeName,
  };
  return [
    Text(language),
    const SizedBox(height: 4),
    ChoiceHeading(copy.anagramYourWord),
    const SizedBox(height: 8),
    Semantics(
      liveRegion: true,
      child: Text(
        picked.isEmpty ? copy.anagramEmpty : copy.anagramWord(run.word),
      ),
    ),
    const SizedBox(height: 8),
    Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        for (var slot = 0; slot < tiles.length; slot++)
          if (slot < picked.length)
            _letter(
              context,
              tiles[picked[slot]],
              copy.anagramRemove(slot + 1, tiles[picked[slot]]),
              placed: true,
              onPressed: act == null
                  ? null
                  : () => act(picked[slot].toString()),
            )
          else
            ExcludeSemantics(
              child: Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainer,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: theme.colorScheme.outlineVariant),
                ),
              ),
            ),
      ],
    ),
    if (!run.reviewing) ...[
      const SizedBox(height: 16),
      ChoiceHeading(copy.anagramAvailable),
      const SizedBox(height: 8),
      Wrap(
        spacing: 6,
        runSpacing: 6,
        children: [
          for (final (index, letter) in tiles.indexed)
            if (!picked.contains(index))
              _letter(
                context,
                letter,
                copy.anagramSelect(index + 1, letter),
                onPressed: act == null ? null : () => act(index.toString()),
              )
            else
              const SizedBox(width: 48, height: 48),
        ],
      ),
      const SizedBox(height: 16),
      FilledButton(
        onPressed: act != null && run.canApply(AnagramRun.submitAction)
            ? () => act(AnagramRun.submitAction)
            : null,
        child: Text(copy.anagramCheck),
      ),
      TextButton(
        onPressed: act != null && run.canApply(AnagramRun.clearAction)
            ? () => act(AnagramRun.clearAction)
            : null,
        child: Text(copy.anagramClear),
      ),
    ] else ...[
      const SizedBox(height: 16),
      Semantics(
        liveRegion: true,
        child: Text(run.correct ? copy.anagramRight : copy.anagramWrong),
      ),
      const SizedBox(height: 8),
      Text(
        copy.anagramAnswers((run.puzzle.answers.toList()..sort()).join(' · ')),
      ),
    ],
  ];
}

Widget _letter(
  BuildContext context,
  String letter,
  String label, {
  required VoidCallback? onPressed,
  bool placed = false,
}) {
  final theme = Theme.of(context);
  final style = OutlinedButton.styleFrom(
    minimumSize: const Size(48, 48),
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
    textStyle: theme.textTheme.titleMedium,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    backgroundColor: placed ? theme.colorScheme.primaryContainer : null,
    foregroundColor: placed ? theme.colorScheme.onPrimaryContainer : null,
    disabledBackgroundColor: placed
        ? theme.colorScheme.surfaceContainerHighest
        : null,
  );
  return Semantics(
    button: true,
    label: label,
    enabled: onPressed != null,
    onTap: onPressed,
    excludeSemantics: true,
    child: OutlinedButton(
      onPressed: onPressed,
      style: style,
      child: Text(letter.toUpperCase()),
    ),
  );
}
