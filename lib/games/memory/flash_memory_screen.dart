import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import '../framework/play/play.dart';
import 'flash_memory_rules.dart';
import 'flash_memory_session.dart';
import 'object_recall_art.dart';
import 'object_recall_rules.dart';

class FlashMemoryScreen extends StatelessWidget {
  const FlashMemoryScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final FlashMemoryStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      FlashMemoryRun,
      FlashMemorySession,
      FlashMemoryConflict
    >(
      initialSeed: initialSeed,
      title: copy.flashMemoryTitle,
      introduction: copy.flashMemoryIntro,
      resultTitle: copy.flashMemoryResult,
      resultSummary: (copy, run) =>
          copy.choiceCorrectCount(run.totalCorrect, run.roundCount),
      tierDescription: (index) {
        final tier = FlashMemoryTier.values[index];
        return copy.flashMemoryScope(tier.rounds, tier.count);
      },
      practice: () => FlashMemoryRun(const FlashMemoryDeck.practice()),
      playRound: _play,
      actions: (
        active: store.activeFlashMemory,
        latest: store.latestFlashMemory,
        start: (seed, tier) => store.startFlashMemory(
          seed: seed,
          tier: FlashMemoryTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveFlashMemory(session, action, activeMs: elapsed),
        saveTime: store.saveFlashMemoryTime,
        discard: store.discardFlashMemory,
      ),
    );
  }
}

PlayRound _play(
  BuildContext context,
  FlashMemoryRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final puzzle = run.puzzle;
  final attribute = puzzle.attribute;
  final study = PlayAsk(copy.flashMemoryStudy, note: copy.flashMemoryStudyHint);
  final question = PlayAsk(
    copy.flashMemoryPrompt(
      attribute.name,
      copy.objectRecallFamily(puzzle.focus.object.family.name),
    ),
  );
  if (run.showing) {
    final scene = puzzle.scene;
    return PlayRound(
      ask: study,
      asks: [question],
      minBoard: PlayGrid.least(scene.length),
      board: PlayExposure(
        id: run.round,
        duration: run.deck.exposure,
        hide: act == null ? null : () => act(FlashMemoryRun.hideAction),
        builder: (context, shown) => RecallGrid(
          run: run,
          count: scene.length,
          instant: true,
          maxAspect: 1.1,
          minAspect: .8,
          face: PlayTone.plain,
          look: (_) => PieceLook.idle,
          content: (index, look, ink) =>
              shown ? _SceneArt(scene[index], ink) : null,
          label: (index) => shown ? _observed(copy, scene[index]) : null,
        ),
      ),
    );
  }
  final right = copy.flashMemoryCorrect(
    _option(copy, attribute, puzzle.options[puzzle.answerIndex]),
  );
  final board = PlayPick(
    run: run,
    send: act,
    count: puzzle.options.length,
    answer: puzzle.answerIndex,
    selected: run.selected,
    label: (index) => _option(copy, attribute, puzzle.options[index]),
    text: (index) => _option(copy, attribute, puzzle.options[index]),
    stimulus: PlayStimulus(
      aspect: 1.1,
      bare: true,
      label: run.reviewing ? _observed(copy, puzzle.focus) : null,
      child: Center(
        child: AspectRatio(
          aspectRatio: 1.1,
          child: PlayGap(
            radius: 20,
            face: PlayTone.plain,
            child: run.reviewing
                ? _SceneArt(puzzle.focus, PlayTone.onFace)
                : null,
          ),
        ),
      ),
    ),
  );
  return PlayRound(
    ask: run.reviewing ? PlayAsk(right) : question,
    asks: [study, question],
    said: run.reviewing ? saidVerdict(context, run.correct, right) : null,
    board: board,
    minBoard: board.least(context),
  );
}

String _option(AppLocalizations copy, SceneAttribute attribute, int value) =>
    switch (attribute) {
      SceneAttribute.quantity => copy.flashMemoryQuantity(value + 1),
      SceneAttribute.mark => copy.objectRecallMark(
        RecallMark.values[value].name,
      ),
      SceneAttribute.setting => copy.flashMemorySetting(
        SceneSetting.values[value].name,
      ),
    };

String _observed(AppLocalizations copy, SceneObject item) =>
    copy.flashMemoryObserved(
      copy.objectRecallFamily(item.object.family.name),
      item.quantity.index + 1,
      copy.objectRecallMark(item.object.mark.name),
      copy.flashMemorySetting(item.setting.name),
    );

/// One or more things on the ground, on a tray or on a shelf, with where
/// they are in words.
class _SceneArt extends StatelessWidget {
  const _SceneArt(this.item, this.ink);

  final SceneObject item;
  final Color ink;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final family = copy.objectRecallFamily(item.object.family.name);
    final setting = copy.flashMemorySetting(item.setting.name);
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 4),
      child: Column(
        children: [
          Expanded(
            flex: 7,
            child: DecoratedBox(
              decoration: switch (item.setting) {
                SceneSetting.plain => const BoxDecoration(),
                SceneSetting.tray => BoxDecoration(
                  color: PlayTone.lit.withValues(alpha: .45),
                  borderRadius: BorderRadius.circular(14),
                ),
                SceneSetting.shelf => BoxDecoration(
                  border: Border(bottom: BorderSide(color: ink, width: 6)),
                ),
              },
              // Three things stand in two rows, so they stay large.
              child: Column(
                children: [
                  if (item.quantity.index == 2) Expanded(child: _things(1)),
                  Expanded(
                    child: _things(
                      item.quantity.index == 2 ? 2 : item.quantity.index + 1,
                    ),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            flex: 3,
            child: PieceText(
              '$family · $setting',
              color: ink,
              size: 20,
              pad: const EdgeInsets.symmetric(horizontal: 2),
            ),
          ),
        ],
      ),
    );
  }

  Widget _things(int count) => Row(
    children: [
      for (var i = 0; i < count; i++)
        Expanded(
          child: ArtOnPiece(ink, pad: .03, child: RecallObjectArt(item.object)),
        ),
    ],
  );
}
