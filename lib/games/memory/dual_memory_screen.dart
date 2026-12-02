import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import '../framework/hidden_study_interval.dart';
import 'dual_memory_rules.dart';
import 'dual_memory_session.dart';

class DualMemoryScreen extends StatelessWidget {
  const DualMemoryScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final DualMemoryStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      DualMemoryRun,
      DualMemorySession,
      DualMemoryConflict
    >(
      initialSeed: initialSeed,
      title: copy.dualMemoryTitle,
      introduction: copy.dualMemoryIntro,
      resultTitle: copy.dualMemoryResult,
      resultSummary: (copy, run) =>
          copy.dualMemoryCount(run.hits, run.opportunities),
      tierDescription: (index) {
        final tier = DualMemoryTier.values[index];
        return copy.dualMemoryScope(tier.rounds, tier.tags, tier.delaySeconds);
      },
      practice: () => DualMemoryRun(const DualMemoryDeck.practice()),
      buildBoard: _board,
      actions: (
        active: store.activeDualMemory,
        latest: store.latestDualMemory,
        start: (seed, tier) => store.startDualMemory(
          seed: seed,
          tier: DualMemoryTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveDualMemory(session, action, activeMs: elapsed),
        saveTime: store.saveDualMemoryTime,
        discard: store.discardDualMemory,
      ),
    );
  }
}

List<Widget> _board(
  BuildContext context,
  DualMemoryRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final theme = Theme.of(context);
  return switch (run.phase) {
    DualMemoryPhase.study => [
      ChoiceHeading(copy.dualMemoryStudy),
      const SizedBox(height: 8),
      Text(copy.dualMemoryStudyHelp),
      const SizedBox(height: 14),
      Wrap(
        spacing: 10,
        runSpacing: 10,
        children: [
          for (final (tag, binding) in run.board.bindings.indexed)
            Semantics(
              label:
                  '${copy.dualMemoryTag(_tag(tag))}, ${_label(copy, binding)}',
              container: true,
              excludeSemantics: true,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                constraints: const BoxConstraints(minWidth: 96),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerLow,
                  border: Border.all(color: theme.colorScheme.outlineVariant),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(_tag(tag), style: theme.textTheme.titleMedium),
                    const SizedBox(height: 6),
                    _Pair(binding),
                  ],
                ),
              ),
            ),
        ],
      ),
      const SizedBox(height: 18),
      FilledButton(
        onPressed: act == null ? null : () => act(DualMemoryRun.hideAction),
        child: Text(copy.dualMemoryHide),
      ),
    ],
    DualMemoryPhase.delay => [
      HiddenStudyInterval(
        duration: run.deck.delay,
        heading: copy.dualMemoryHidden,
        waiting: copy.dualMemoryWait,
        ready: copy.dualMemoryReady,
        revealLabel: copy.dualMemoryStart,
        reveal: act == null ? null : () => act(DualMemoryRun.beginAction),
      ),
    ],
    DualMemoryPhase.recall => [
      Text(
        copy.dualMemoryPrompt(run.answers.length + 1, run.board.probes.length),
      ),
      const SizedBox(height: 8),
      ChoiceHeading(copy.dualMemoryAsk(_tag(run.current.tag))),
      const SizedBox(height: 12),
      Wrap(
        spacing: 10,
        runSpacing: 10,
        children: [
          for (final (index, option) in run.current.options.indexed)
            OutlinedButton(
              onPressed: act == null ? null : () => act('$index'),
              style: OutlinedButton.styleFrom(minimumSize: const Size(96, 52)),
              child: Semantics(
                label: _label(copy, option),
                excludeSemantics: true,
                child: _Pair(option),
              ),
            ),
        ],
      ),
    ],
    DualMemoryPhase.review => [
      ChoiceHeading(
        copy.dualMemoryCount(run.roundHits, run.board.probes.length),
      ),
      const SizedBox(height: 12),
      for (final (index, probe) in run.board.probes.indexed)
        _ReviewBinding(
          tag: probe.tag,
          selected: probe.options[run.answers[index]],
          expected: run.board.bindings[probe.tag],
        ),
    ],
  };
}

class _Pair extends StatelessWidget {
  const _Pair(this.binding);

  final DualMemoryBinding binding;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final icon = switch (binding.shape) {
      DualMemoryShape.circle => Icons.circle_outlined,
      DualMemoryShape.square => Icons.crop_square_rounded,
      DualMemoryShape.triangle => Icons.change_history_rounded,
      DualMemoryShape.diamond => Icons.crop_square_rounded,
      DualMemoryShape.star => Icons.star_border_rounded,
      DualMemoryShape.hexagon => Icons.hexagon_outlined,
    };
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox.square(
          dimension: 28,
          child: binding.shape == DualMemoryShape.diamond
              ? Transform.rotate(
                  angle: math.pi / 4,
                  child: Icon(icon, size: 23),
                )
              : Icon(icon, size: 28),
        ),
        const SizedBox(width: 8),
        Text('${binding.badge}', style: theme.textTheme.titleLarge),
      ],
    );
  }
}

class _ReviewBinding extends StatelessWidget {
  const _ReviewBinding({
    required this.tag,
    required this.selected,
    required this.expected,
  });

  final int tag;
  final DualMemoryBinding selected;
  final DualMemoryBinding expected;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              copy.dualMemoryTag(_tag(tag)),
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 4),
            if (selected != expected) ...[
              Text(copy.dualMemorySelected(_label(copy, selected))),
              const SizedBox(height: 4),
            ],
            Text(copy.dualMemoryExpected(_label(copy, expected))),
          ],
        ),
      ),
    );
  }
}

String _tag(int index) => String.fromCharCode(65 + index);

String _label(AppLocalizations copy, DualMemoryBinding binding) {
  final shape = switch (binding.shape) {
    DualMemoryShape.circle => copy.dualMemoryCircle,
    DualMemoryShape.square => copy.dualMemorySquare,
    DualMemoryShape.triangle => copy.dualMemoryTriangle,
    DualMemoryShape.diamond => copy.dualMemoryDiamond,
    DualMemoryShape.star => copy.dualMemoryStar,
    DualMemoryShape.hexagon => copy.dualMemoryHexagon,
  };
  return copy.dualMemoryPair(shape, binding.badge);
}
