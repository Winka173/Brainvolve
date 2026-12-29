import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import '../framework/play/play.dart';
import '../framework/recall_round.dart';
import '../language/language_pick.dart';
import 'story_recall_rules.dart';
import 'story_recall_session.dart';
import '../language/language_choice.dart';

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
    final language = languageForLocale(
      Localizations.localeOf(context),
      StoryRecallDeck.languages,
    );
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
      playRound: _play,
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

PlayRound _play(
  BuildContext context,
  StoryRecallRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final story = run.story;
  final direction = wordDirection(run.deck.language);
  final passage = story.paragraphs.join('\n\n');
  switch (run.phase) {
    case StoryRecallPhase.read:
      return PlayRound(
        ask: PlayAsk(story.title),
        board: LayoutBuilder(
          builder: (context, box) {
            final width = math.min(box.maxWidth, 620.0);
            PlayStimulus at(double size) => PlayStimulus.text(
              passage,
              reading: true,
              size: size,
              direction: direction,
            );
            // As large as the whole story fits.
            final page = [26.0, 24.0, 22.0, 20.0]
                .map(at)
                .firstWhere(
                  (page) => page.natural(context, width)! + 28 <= box.maxHeight,
                  orElse: () => at(18),
                );
            return Center(
              child: SizedBox(
                width: width,
                height: math.min(
                  page.natural(context, width)! + 28,
                  box.maxHeight,
                ),
                child: page,
              ),
            );
          },
        ),
        action: FilledButton(
          onPressed: act == null ? null : () => act(StoryRecallRun.hideAction),
          child: Text(copy.storyRecallHide),
        ),
      );
    case StoryRecallPhase.delay:
      return hiddenRound(
        context,
        duration: run.deck.delay,
        heading: copy.storyRecallHidden,
        waiting: copy.storyRecallWait,
        ready: copy.storyRecallReady,
        label: copy.storyRecallAsk,
        reveal: act == null ? null : () => act(StoryRecallRun.askAction),
        board: const Center(child: CuePiece.empty(aspect: 1.5)),
      );
    case StoryRecallPhase.questions:
      final board = PlayPick(
        run: run,
        send: act,
        buffered: false,
        count: run.current.options.length,
        answer: run.current.answer,
        selected: null,
        label: (index) => run.current.options[index],
        text: (index) => run.current.options[index],
        textDirection: direction,
      );
      return PlayRound(
        ask: PlayAsk(
          run.current.prompt,
          note: copy.storyRecallQuestion(
            run.answers.length + 1,
            story.questions.length,
          ),
        ),
        asks: [
          for (final (index, question) in story.questions.indexed)
            PlayAsk(
              question.prompt,
              note: copy.storyRecallQuestion(index + 1, story.questions.length),
            ),
        ],
        board: board,
        minBoard: board.least(context),
      );
    case StoryRecallPhase.review:
      final hits = copy.choiceCorrectCount(
        run.currentHits,
        story.questions.length,
      );
      return PlayRound(
        ask: PlayAsk(hits),
        said: saidVerdict(context, run.correct, hits),
        auto: false,
        board: RecallReview([
          for (final (index, prompt) in story.questions.indexed)
            (
              right: run.answers[index] == prompt.answer,
              lead: null,
              title: prompt.prompt,
              chosen: run.answers[index] == prompt.answer
                  ? null
                  : copy.storyRecallSelected(
                      prompt.options[run.answers[index]],
                    ),
              answer: copy.storyRecallAnswer(prompt.options[prompt.answer]),
              reason: story.paragraphs[prompt.paragraph],
            ),
        ], direction: direction),
      );
  }
}
