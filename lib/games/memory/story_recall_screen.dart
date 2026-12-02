import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import '../framework/hidden_study_interval.dart';
import '../language/word_builder_rules.dart';
import 'story_recall_rules.dart';
import 'story_recall_session.dart';

class StoryRecallScreen extends StatelessWidget {
  const StoryRecallScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final StoryRecallStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final language = Localizations.localeOf(context).languageCode == 'vi'
        ? WordLanguage.vietnamese
        : WordLanguage.english;
    return ChoiceTrainingScreen<
      StoryRecallRun,
      StoryRecallSession,
      StoryRecallConflict
    >(
      initialSeed: initialSeed,
      title: copy.storyRecallTitle,
      introduction: copy.storyRecallIntro,
      resultTitle: copy.storyRecallResult,
      resultSummary: (copy, run) =>
          copy.choiceCorrectCount(run.hits, run.opportunities),
      tierDescription: (index) {
        final tier = StoryRecallTier.values[index];
        return copy.storyRecallScope(
          tier.rounds,
          tier.depth,
          tier.delaySeconds,
        );
      },
      practice: () => StoryRecallRun(StoryRecallDeck.practice(language)),
      buildBoard: _board,
      actions: (
        active: store.activeStoryRecall,
        latest: store.latestStoryRecall,
        start: (seed, tier) => store.startStoryRecall(
          seed: seed,
          tier: StoryRecallTier.values[tier],
          language: language,
        ),
        save: (session, action, elapsed) =>
            store.saveStoryRecall(session, action, activeMs: elapsed),
        saveTime: store.saveStoryRecallTime,
        discard: store.discardStoryRecall,
      ),
    );
  }
}

List<Widget> _board(
  BuildContext context,
  StoryRecallRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final theme = Theme.of(context);
  final story = run.story;
  return switch (run.phase) {
    StoryRecallPhase.read => [
      ChoiceHeading(story.title),
      const SizedBox(height: 12),
      Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: theme.colorScheme.outlineVariant),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final (index, paragraph) in story.paragraphs.indexed)
              Padding(
                padding: EdgeInsets.only(top: index == 0 ? 0 : 12),
                child: Text(
                  paragraph,
                  style: theme.textTheme.bodyLarge?.copyWith(height: 1.55),
                ),
              ),
          ],
        ),
      ),
      const SizedBox(height: 18),
      FilledButton(
        onPressed: act == null ? null : () => act(StoryRecallRun.hideAction),
        child: Text(copy.storyRecallHide),
      ),
    ],
    StoryRecallPhase.delay => [
      HiddenStudyInterval(
        duration: run.deck.delay,
        heading: copy.storyRecallHidden,
        waiting: copy.storyRecallWait,
        ready: copy.storyRecallReady,
        revealLabel: copy.storyRecallAsk,
        reveal: act == null ? null : () => act(StoryRecallRun.askAction),
      ),
    ],
    StoryRecallPhase.questions => [
      Text(
        copy.storyRecallQuestion(
          run.answers.length + 1,
          story.questions.length,
        ),
      ),
      const SizedBox(height: 8),
      ChoiceHeading(run.current.prompt),
      const SizedBox(height: 14),
      for (final (index, option) in run.current.options.indexed)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: OutlinedButton(
            onPressed: act == null ? null : () => act('$index'),
            style: OutlinedButton.styleFrom(minimumSize: const Size(48, 48)),
            child: Text(option, textAlign: TextAlign.center),
          ),
        ),
    ],
    StoryRecallPhase.review => [
      ChoiceHeading(
        copy.choiceCorrectCount(run.currentHits, story.questions.length),
      ),
      const SizedBox(height: 12),
      for (final (index, prompt) in story.questions.indexed)
        Card(
          margin: const EdgeInsets.only(bottom: 10),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(prompt.prompt, style: theme.textTheme.titleMedium),
                const SizedBox(height: 6),
                if (run.answers[index] != prompt.answer)
                  Text(
                    copy.storyRecallSelected(
                      prompt.options[run.answers[index]],
                    ),
                  ),
                Text(copy.storyRecallAnswer(prompt.options[prompt.answer])),
                const SizedBox(height: 8),
                Text(
                  story.paragraphs[prompt.paragraph],
                  style: theme.textTheme.bodyMedium?.copyWith(height: 1.5),
                ),
              ],
            ),
          ),
        ),
    ],
  };
}
