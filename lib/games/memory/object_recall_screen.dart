import 'dart:async';

import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import 'object_recall_art.dart';
import 'object_recall_rules.dart';
import 'object_recall_session.dart';

class ObjectRecallScreen extends StatelessWidget {
  const ObjectRecallScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final ObjectRecallStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      ObjectRecallRun,
      ObjectRecallSession,
      ObjectRecallConflict
    >(
      initialSeed: initialSeed,
      title: copy.objectRecallTitle,
      introduction: copy.objectRecallIntro,
      resultTitle: copy.objectRecallResult,
      resultSummary: (copy, run) =>
          copy.objectRecallHits(run.hits, run.opportunities),
      tierDescription: (index) {
        final tier = ObjectRecallTier.values[index];
        return copy.objectRecallScope(
          tier.rounds,
          tier.targets,
          tier.delaySeconds,
        );
      },
      practice: () => ObjectRecallRun(ObjectRecallDeck.practice()),
      buildBoard: _board,
      actions: (
        active: store.activeObjectRecall,
        latest: store.latestObjectRecall,
        start: (seed, tier) => store.startObjectRecall(
          seed: seed,
          tier: ObjectRecallTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveObjectRecall(session, action, activeMs: elapsed),
        saveTime: store.saveObjectRecallTime,
        discard: store.discardObjectRecall,
      ),
    );
  }
}

List<Widget> _board(
  BuildContext context,
  ObjectRecallRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final targets = run.puzzle.targets;
  return switch (run.phase) {
    ObjectRecallPhase.study => [
      ChoiceHeading(copy.objectRecallStudy),
      const SizedBox(height: 8),
      Text(copy.objectRecallObserveHint),
      const SizedBox(height: 16),
      _tray(objects: targets),
      const SizedBox(height: 20),
      FilledButton(
        onPressed: act == null ? null : () => act(ObjectRecallRun.hideAction),
        child: Text(copy.objectRecallHide),
      ),
    ],
    ObjectRecallPhase.delay => [
      _Delay(
        duration: run.deck.delay,
        show: act == null ? null : () => act(ObjectRecallRun.revealAction),
      ),
    ],
    ObjectRecallPhase.recognition || ObjectRecallPhase.review => [
      ChoiceHeading(copy.objectRecallRecognize),
      const SizedBox(height: 8),
      Semantics(
        liveRegion: true,
        child: Text(
          copy.objectRecallSelection(run.selected.length, targets.length),
        ),
      ),
      const SizedBox(height: 12),
      _tray(objects: run.puzzle.options, run: run, act: act),
      const SizedBox(height: 16),
      if (run.reviewing)
        Semantics(
          liveRegion: true,
          child: Text(copy.objectRecallHits(run.roundHits, targets.length)),
        )
      else
        FilledButton(
          onPressed: act != null && run.canApply(ObjectRecallRun.submitAction)
              ? () => act(ObjectRecallRun.submitAction)
              : null,
          child: Text(copy.objectRecallCheck),
        ),
    ],
  };
}

Widget _tray({
  required List<RecallObject> objects,
  ObjectRecallRun? run,
  ValueChanged<String>? act,
}) => LayoutBuilder(
  builder: (context, constraints) {
    final width = constraints.maxWidth;
    const gap = 8.0;
    final columns = width >= 490
        ? 5
        : width >= 345
        ? 4
        : 3;
    return Wrap(
      spacing: gap,
      runSpacing: gap,
      children: [
        for (final (index, object) in objects.indexed)
          SizedBox(
            width: (width - (columns - 1) * gap) / columns - .1,
            child: _ObjectCard(
              object: object,
              selected: run?.selected.contains(index) ?? false,
              appeared: run?.reviewing == true
                  ? run!.puzzle.contains(object)
                  : null,
              interactive: run != null && !run.reviewing,
              action:
                  act != null && run?.canApply(index.toRadixString(16)) == true
                  ? () => act(index.toRadixString(16))
                  : null,
            ),
          ),
      ],
    );
  },
);

class _ObjectCard extends StatelessWidget {
  const _ObjectCard({
    required this.object,
    required this.selected,
    required this.appeared,
    required this.interactive,
    required this.action,
  });

  final RecallObject object;
  final bool selected;
  final bool? appeared;
  final bool interactive;
  final VoidCallback? action;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final name = copy.objectRecallFamily(object.family.name);
    final description = copy.objectRecallDescription(
      name,
      copy.objectRecallMark(object.mark.name),
    );
    final status = appeared == null
        ? description
        : copy.objectRecallReviewed(description, appeared! ? 'seen' : 'new');
    final wrongSelection = appeared == false && selected;
    final correctObject = appeared == true;
    final surface = wrongSelection
        ? colors.errorContainer
        : correctObject || selected
        ? colors.primaryContainer
        : colors.surfaceContainerLow;
    final border = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
    );
    final artwork = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Stack(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3),
                child: RecallObjectArt(object),
              ),
              if (correctObject || wrongSelection || selected)
                PositionedDirectional(
                  top: 0,
                  end: 0,
                  child: Icon(
                    wrongSelection ? Icons.close_rounded : Icons.check_rounded,
                    size: 14,
                    color: wrongSelection
                        ? colors.onErrorContainer
                        : colors.onPrimaryContainer,
                  ),
                ),
            ],
          ),
          Text(
            name,
            textAlign: TextAlign.center,
            style: theme.textTheme.labelMedium,
          ),
        ],
      ),
    );
    return Semantics(
      label: status,
      excludeSemantics: true,
      button: interactive,
      enabled: interactive ? action != null : null,
      selected: interactive ? selected : null,
      onTap: action,
      child: interactive
          ? OutlinedButton(
              onPressed: action,
              style: OutlinedButton.styleFrom(
                padding: EdgeInsets.zero,
                minimumSize: const Size(48, 48),
                backgroundColor: surface,
                disabledBackgroundColor: surface,
                side: BorderSide(
                  color: selected ? colors.primary : colors.outlineVariant,
                ),
                shape: border,
              ),
              child: artwork,
            )
          : Material(
              color: surface,
              shape: border.copyWith(
                side: BorderSide(color: colors.outlineVariant),
              ),
              child: artwork,
            ),
    );
  }
}

class _Delay extends StatefulWidget {
  const _Delay({required this.duration, required this.show});

  final Duration duration;
  final VoidCallback? show;

  @override
  State<_Delay> createState() => _DelayState();
}

class _DelayState extends State<_Delay> {
  late final Timer _timer;
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer(widget.duration, () => setState(() => _ready = true));
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 16),
        const Icon(Icons.visibility_off_outlined, size: 46),
        const SizedBox(height: 12),
        Center(child: ChoiceHeading(copy.objectRecallHidden)),
        const SizedBox(height: 8),
        Semantics(
          liveRegion: true,
          child: Text(
            _ready ? copy.objectRecallReady : copy.objectRecallWait,
            textAlign: TextAlign.center,
          ),
        ),
        const SizedBox(height: 20),
        FilledButton(
          onPressed: _ready ? widget.show : null,
          child: Text(copy.objectRecallReveal),
        ),
      ],
    );
  }
}
