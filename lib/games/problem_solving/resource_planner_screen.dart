import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/buffered_round_input.dart';
import '../framework/choice_training_screen.dart';
import '../speed/color_rush_screen.dart';
import 'resource_planner_rules.dart';
import 'resource_planner_session.dart';

class ResourcePlannerScreen extends StatelessWidget {
  const ResourcePlannerScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final ResourcePlannerStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      ResourcePlannerRun,
      ResourcePlannerSession,
      ResourcePlannerConflict
    >(
      initialSeed: initialSeed,
      title: copy.resourcePlannerTitle,
      introduction: copy.resourcePlannerIntro,
      resultTitle: copy.resourcePlannerResult,
      resultSummary: (copy, run) =>
          copy.resourcePlannerSummary(run.totalCorrect, run.roundCount),
      tierDescription: (index) {
        final tier = ResourcePlannerTier.values[index];
        return copy.resourcePlannerScope(tier.rounds, tier.doors, tier.helpers);
      },
      practice: () => ResourcePlannerRun(ResourcePlannerDeck.practice()),
      buildBoard: (context, run, act) => [
        BufferedRoundInput(
          key: ValueKey(run.round),
          run: run,
          send: act,
          builder: (context, submit) => _PlannerBoard(run, submit),
        ),
      ],
      actions: (
        active: store.activeResourcePlanner,
        latest: store.latestResourcePlanner,
        start: (seed, tier) => store.startResourcePlanner(
          seed: seed,
          tier: ResourcePlannerTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveResourcePlanner(session, action, activeMs: elapsed),
        saveTime: store.saveResourcePlannerTime,
        discard: store.discardResourcePlanner,
      ),
    );
  }
}

String keyName(AppLocalizations copy, int key) =>
    copy.resourcePlannerKey(categoryName(copy, RushCategory.values[key]));

String helperName(AppLocalizations copy, int helper) =>
    copy.resourcePlannerHelper(helper + 1);

class _PlannerBoard extends StatelessWidget {
  const _PlannerBoard(this.run, this.submit);

  final ResourcePlannerRun run;
  final ValueChanged<String> submit;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final puzzle = run.puzzle;
    VoidCallback? perform(String action) =>
        run.canApply(action) ? () => submit(action) : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ChoiceHeading(
          !run.reviewing
              ? copy.resourcePlannerPrompt
              : run.correct
              ? copy.resourcePlannerCorrect
              : copy.resourcePlannerIncorrect,
        ),
        const SizedBox(height: 8),
        Text(
          copy.resourcePlannerHelpersTitle,
          style: Theme.of(context).textTheme.titleSmall,
        ),
        const SizedBox(height: 4),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final (h, helper) in puzzle.helpers.indexed)
              Semantics(
                container: true,
                label: copy.resourcePlannerHelperText(
                  helperName(copy, h),
                  helper.keys.map((k) => keyName(copy, k)).join(', '),
                  run.load(h),
                  helper.load,
                ),
                excludeSemantics: true,
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: run.load(h) > helper.load
                          ? colors.error
                          : colors.outlineVariant,
                      width: run.load(h) > helper.load ? 2 : 1,
                    ),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('${h + 1}'),
                      const SizedBox(width: 6),
                      for (final key in helper.keys.toList()..sort())
                        Padding(
                          padding: const EdgeInsets.only(right: 2),
                          child: RushToken(RushCategory.values[key], size: 18),
                        ),
                      const SizedBox(width: 6),
                      Text('${run.load(h)}/${helper.load}'),
                    ],
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 10),
        Text(
          copy.resourcePlannerDoorsTitle,
          style: Theme.of(context).textTheme.titleSmall,
        ),
        const SizedBox(height: 4),
        for (final (d, key) in puzzle.doors.indexed)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: OutlinedButton(
              style: OutlinedButton.styleFrom(
                alignment: AlignmentDirectional.centerStart,
                minimumSize: const Size(0, 44),
              ),
              onPressed: run.reviewing
                  ? null
                  : perform(ResourcePlannerRun.doorAction(d)),
              child: Semantics(
                excludeSemantics: true,
                label: copy.resourcePlannerDoor(
                  d + 1,
                  keyName(copy, key),
                  run.plan[d] == null
                      ? copy.resourcePlannerNobody
                      : helperName(copy, run.plan[d]!),
                ),
                child: Row(
                  children: [
                    Text('${d + 1}.'),
                    const SizedBox(width: 8),
                    RushToken(RushCategory.values[key], size: 22),
                    const SizedBox(width: 8),
                    const Icon(Icons.arrow_forward, size: 16),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        run.plan[d] == null
                            ? copy.resourcePlannerNobody
                            : helperName(copy, run.plan[d]!),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        const SizedBox(height: 6),
        if (!run.reviewing) ...[
          Text(copy.resourcePlannerHelp),
          if (run.exhausted) Text(copy.spatialGridLimit),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton(
              onPressed: perform(ResourcePlannerRun.clearAction),
              child: Text(copy.resourcePlannerClear),
            ),
          ),
          FilledButton(
            onPressed: perform(ResourcePlannerRun.checkAction),
            child: Text(copy.resourcePlannerCheck),
          ),
        ],
      ],
    );
  }
}
