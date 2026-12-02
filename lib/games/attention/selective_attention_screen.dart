import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import '../framework/timed_exposure.dart';
import '../memory/memory_matrix_grid.dart';
import '../memory/memory_matrix_rules.dart';
import 'selective_attention_rules.dart';
import 'selective_attention_session.dart';

class SelectiveAttentionScreen extends StatefulWidget {
  const SelectiveAttentionScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final SelectiveAttentionStore store;

  @override
  State<SelectiveAttentionScreen> createState() =>
      _SelectiveAttentionScreenState();
}

class _SelectiveAttentionScreenState extends State<SelectiveAttentionScreen> {
  var _mode = SelectiveAttentionMode.untimed;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final store = widget.store;
    return ChoiceTrainingScreen<
      SelectiveAttentionRun,
      SelectiveAttentionSession,
      SelectiveAttentionConflict
    >(
      initialSeed: widget.initialSeed,
      title: copy.selectiveAttentionTitle,
      introduction: copy.selectiveAttentionIntro,
      resultTitle: copy.selectiveAttentionResult,
      resultSummary: (copy, run) => copy.selectiveAttentionSummary(
        run.hits,
        run.targetCount,
        run.withheld,
        run.roundCount - run.targetCount,
        run.targetCount - run.hits,
        run.falseAlarms,
      ),
      tierDescription: (index) {
        final tier = SelectiveAttentionTier.values[index];
        return copy.selectiveAttentionScope(
          tier.rounds,
          tier.shapes,
          tier.textures,
        );
      },
      setupExtra: _modePicker,
      practice: () => SelectiveAttentionRun(
        SelectiveAttentionDeck.practice(),
        SelectiveAttentionMode.untimed,
      ),
      buildBoard: _board,
      actions: (
        active: store.activeSelectiveAttention,
        latest: store.latestSelectiveAttention,
        start: (seed, tier) => store.startSelectiveAttention(
          seed: seed,
          tier: SelectiveAttentionTier.values[tier],
          mode: _mode,
        ),
        save: (session, action, elapsed) =>
            store.saveSelectiveAttention(session, action, activeMs: elapsed),
        saveTime: store.saveSelectiveAttentionTime,
        discard: store.discardSelectiveAttention,
      ),
    );
  }

  Widget _modePicker(BuildContext context, bool locked) {
    final copy = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ChoiceHeading(copy.selectiveAttentionMode),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final mode in SelectiveAttentionMode.values)
              ChoiceChip(
                selected: _mode == mode,
                label: Text(
                  mode == SelectiveAttentionMode.untimed
                      ? copy.historySelfPaced
                      : copy.historyTimed,
                ),
                onSelected: locked ? null : (_) => setState(() => _mode = mode),
              ),
          ],
        ),
      ],
    );
  }
}

List<Widget> _board(
  BuildContext context,
  SelectiveAttentionRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final target = run.deck.target;
  final stimulus = run.stimulus.tile;
  return [
    _Stimulus(
      title: copy.selectiveAttentionTarget,
      tile: target,
      isTarget: true,
    ),
    const SizedBox(height: 12),
    if (run.reviewing) ...[
      _Stimulus(title: copy.selectiveAttentionCue, tile: stimulus),
      const SizedBox(height: 10),
      Text(switch ((run.valid, run.pressed)) {
        (true, true) => copy.selectiveAttentionHit,
        (true, false) => copy.selectiveAttentionMiss,
        (false, true) => copy.selectiveAttentionFalseAlarm,
        (false, false) => copy.selectiveAttentionWithheld,
      }),
    ] else if (run.showing)
      if (run.timed)
        TimedExposure(
          key: ValueKey(run.round),
          duration: Duration(milliseconds: run.remainingMs),
          visible: _Response(run: run, act: act),
          concealed: const SizedBox(height: 48),
          hide: act == null
              ? null
              : () => act(SelectiveAttentionRun.passAction),
        )
      else
        _Response(run: run, act: act)
    else ...[
      Text(
        run.timed
            ? copy.selectiveAttentionTimedHelp
            : copy.selectiveAttentionManualHelp,
      ),
      const SizedBox(height: 8),
      FilledButton(
        onPressed: act == null
            ? null
            : () => act(SelectiveAttentionRun.showAction),
        child: Text(copy.selectiveAttentionShow),
      ),
    ],
  ];
}

class _Response extends StatelessWidget {
  const _Response({required this.run, required this.act});

  final SelectiveAttentionRun run;
  final ValueChanged<String>? act;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final answer = act;
    return CallbackShortcuts(
      bindings: {
        if (answer != null) ...{
          const SingleActivator(LogicalKeyboardKey.keyR): () =>
              answer(SelectiveAttentionRun.respondAction),
          if (!run.timed)
            const SingleActivator(LogicalKeyboardKey.keyS): () =>
                answer(SelectiveAttentionRun.passAction),
        },
      },
      child: Focus(
        autofocus: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Stimulus(
              title: copy.selectiveAttentionCue,
              tile: run.stimulus.tile,
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: answer == null
                  ? null
                  : () => answer(SelectiveAttentionRun.respondAction),
              child: Text(copy.selectiveAttentionRespond),
            ),
            if (!run.timed)
              OutlinedButton(
                onPressed: answer == null
                    ? null
                    : () => answer(SelectiveAttentionRun.passAction),
                child: Text(copy.selectiveAttentionPass),
              ),
          ],
        ),
      ),
    );
  }
}

class _Stimulus extends StatelessWidget {
  const _Stimulus({
    required this.title,
    required this.tile,
    this.isTarget = false,
  });

  final String title;
  final MatrixTile tile;
  final bool isTarget;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final label = copy.selectiveAttentionDescription(
      title,
      matrixShapeName(copy, tile.shape),
      matrixTextureName(copy, tile.texture),
    );
    final ink = isTarget ? colors.onPrimaryContainer : colors.onSurface;
    return Semantics(
      container: true,
      excludeSemantics: true,
      label: label,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: isTarget
              ? colors.primaryContainer
              : colors.surfaceContainerLow,
          border: Border.all(
            color: isTarget ? colors.primary : colors.outlineVariant,
          ),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              SizedBox.square(
                dimension: 50,
                child: Center(
                  child: Transform.scale(
                    scale: 1.35,
                    child: MemoryMatrixToken(
                      shape: tile.shape,
                      texture: tile.texture,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  style: Theme.of(
                    context,
                  ).textTheme.titleMedium?.copyWith(color: ink),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
