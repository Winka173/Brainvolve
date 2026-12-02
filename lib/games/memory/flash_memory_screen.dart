import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import '../framework/timed_exposure.dart';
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
      buildBoard: _board,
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

List<Widget> _board(
  BuildContext context,
  FlashMemoryRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final puzzle = run.puzzle;
  final focus = copy.objectRecallFamily(puzzle.focus.object.family.name);
  if (run.showing) {
    final hide = act == null ? null : () => act(FlashMemoryRun.hideAction);
    return [
      TimedExposure(
        key: ValueKey(run.round),
        duration: run.deck.exposure,
        hide: hide,
        visible: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ChoiceHeading(copy.flashMemoryStudy),
            const SizedBox(height: 8),
            Text(copy.flashMemoryStudyHint),
            const SizedBox(height: 12),
            _Scene(items: puzzle.scene),
          ],
        ),
        concealed: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ChoiceHeading(copy.flashMemoryConcealed),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: hide,
              child: Text(copy.flashMemoryContinue),
            ),
          ],
        ),
      ),
    ];
  }
  return [
    ChoiceHeading(copy.flashMemoryPrompt(puzzle.attribute.name, focus)),
    const SizedBox(height: 12),
    for (final (index, option) in puzzle.options.indexed)
      Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: OutlinedButton(
          onPressed: act == null ? null : () => act('$index'),
          style: OutlinedButton.styleFrom(minimumSize: const Size(48, 48)),
          child: Text(_option(copy, puzzle.attribute, option)),
        ),
      ),
    if (run.reviewing) ...[
      const SizedBox(height: 10),
      Semantics(
        liveRegion: true,
        child: Text(
          copy.flashMemoryCorrect(
            _option(copy, puzzle.attribute, puzzle.options[puzzle.answerIndex]),
          ),
        ),
      ),
      const SizedBox(height: 10),
      _Scene(items: [puzzle.focus]),
    ],
  ];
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

class _Scene extends StatelessWidget {
  const _Scene({required this.items});

  final List<SceneObject> items;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, limits) {
        const gap = 8.0;
        final columns = limits.maxWidth >= 475 ? 3 : 2;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final item in items)
              SizedBox(
                width: (limits.maxWidth - (columns - 1) * gap) / columns - .1,
                child: _SceneTile(item: item),
              ),
          ],
        );
      },
    );
  }
}

class _SceneTile extends StatelessWidget {
  const _SceneTile({required this.item});

  final SceneObject item;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final family = copy.objectRecallFamily(item.object.family.name);
    final setting = copy.flashMemorySetting(item.setting.name);
    final quantity = item.quantity.index + 1;
    return Semantics(
      container: true,
      label: copy.flashMemoryObserved(
        family,
        quantity,
        copy.objectRecallMark(item.object.mark.name),
        setting,
      ),
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.fromLTRB(6, 7, 6, 10),
        decoration: BoxDecoration(
          color: colors.surfaceContainerLow,
          border: Border.all(color: colors.outlineVariant),
          borderRadius: BorderRadius.circular(13),
        ),
        child: Column(
          children: [
            SizedBox(
              width: 130,
              child: Container(
                padding: const EdgeInsets.only(bottom: 4),
                decoration: switch (item.setting) {
                  SceneSetting.plain => null,
                  SceneSetting.tray => BoxDecoration(
                    color: colors.tertiaryContainer,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  SceneSetting.shelf => BoxDecoration(
                    border: Border(
                      bottom: BorderSide(color: colors.primary, width: 4),
                    ),
                  ),
                },
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var index = 0; index < quantity; index++)
                      Flexible(
                        child: SizedBox(
                          width: 53,
                          height: 46,
                          child: RecallObjectArt(item.object),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              family,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleSmall,
            ),
            Text(
              setting,
              textAlign: TextAlign.center,
              style: theme.textTheme.labelMedium,
            ),
          ],
        ),
      ),
    );
  }
}
