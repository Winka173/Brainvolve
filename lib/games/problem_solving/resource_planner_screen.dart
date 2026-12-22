import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import '../framework/play/play.dart';
import '../speed/color_rush_screen.dart';
import 'machine_round.dart';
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
      playRound: _play,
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

PlayRound _play(
  BuildContext context,
  ResourcePlannerRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final puzzle = run.puzzle;
  final doors = puzzle.doors.length;
  final rows = (doors / 2).ceil();
  return machineRound(
    context,
    run: run,
    act: act,
    prompt: copy.resourcePlannerPrompt,
    solved: copy.resourcePlannerCorrect,
    failed: copy.resourcePlannerIncorrect,
    help: copy.resourcePlannerHelp,
    exhausted: run.exhausted,
    check: (copy.resourcePlannerCheck, ResourcePlannerRun.checkAction),
    quiet: [(copy.resourcePlannerClear, ResourcePlannerRun.clearAction)],
    minBoard: 130 + rows * 60 + 44,
    board: (send, press) => LayoutBuilder(
      builder: (context, box) {
        final helpers = Row(
          spacing: 7,
          children: [
            for (var h = 0; h < puzzle.helpers.length; h++)
              Expanded(
                child: _Helper(run: run, index: h),
              ),
          ],
        );
        final board = PlayGrid(
          count: doors,
          minAspect: .3,
          maxAspect: .6,
          builder: (context, d) => _Door(
            run: run,
            index: d,
            onTap: press(ResourcePlannerRun.doorAction(d)),
          ),
        );
        if (PlayFrame.sideways(context)) {
          return Row(
            spacing: 14,
            children: [
              Expanded(flex: 4, child: helpers),
              Expanded(flex: 5, child: board),
            ],
          );
        }
        return Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: 170 + rows * 104),
            child: Column(
              spacing: 16,
              children: [
                SizedBox(
                  height: (box.maxHeight * .32).clamp(104, 160),
                  child: helpers,
                ),
                Expanded(child: board),
              ],
            ),
          ),
        );
      },
    ),
  );
}

/// A helper with the keys they carry, over one place for each door they can
/// open. A door too many hangs out at the end with a cross.
class _Helper extends StatelessWidget {
  const _Helper({required this.run, required this.index});

  final ResourcePlannerRun run;
  final int index;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final tone = PlayTheme.of(context);
    final helper = run.puzzle.helpers[index];
    final load = run.load(index);
    final over = load > helper.load;
    final keys = helper.keys.toList()..sort();
    return Semantics(
      container: true,
      label: copy.resourcePlannerHelperText(
        helperName(copy, index),
        helper.keys.map((k) => keyName(copy, k)).join(', '),
        load,
        helper.load,
      ),
      excludeSemantics: true,
      child: PlayWell(
        radius: 16,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(5, 6, 5, 7),
          child: Column(
            spacing: 5,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Flexible(
                    child: Icon(
                      Icons.person_rounded,
                      color: tone.ink,
                      size: 24,
                    ),
                  ),
                  Text(
                    '${index + 1}',
                    textScaler: TextScaler.noScaling,
                    style: playText(context, 21, display: true, height: 1.1),
                  ),
                ],
              ),
              Expanded(
                child: CellPiece(
                  child: Padding(
                    padding: const EdgeInsets.all(4),
                    child: CellRow(
                      count: keys.length,
                      spacing: 3,
                      maxCell: 40,
                      pad: 0,
                      builder: (i) => FittedBox(
                        child: RushToken(
                          RushCategory.values[keys[i]],
                          size: 40,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              SizedBox(
                height: 20,
                child: FittedBox(
                  child: Row(
                    spacing: 5,
                    children: [
                      for (var i = 0; i < math.max(load, helper.load); i++)
                        Container(
                          width: 20,
                          height: 20,
                          decoration: BoxDecoration(
                            color: i < load
                                ? (i >= helper.load ? PlayTone.wrong : tone.ink)
                                : null,
                            border: Border.all(
                              color: over && i >= helper.load
                                  ? PlayTone.wrong
                                  : tone.ink,
                              width: 2.5,
                            ),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: i >= helper.load
                              ? const Center(
                                  child: VerdictMark(
                                    false,
                                    1,
                                    PlayTone.onVerdict,
                                    10,
                                  ),
                                )
                              : null,
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A door: the key it needs and who opens it.
class _Door extends StatelessWidget {
  const _Door({required this.run, required this.index, required this.onTap});

  final ResourcePlannerRun run;
  final int index;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final key = run.puzzle.doors[index];
    final helper = run.plan[index];
    final fine =
        helper != null && run.load(helper) <= run.puzzle.helpers[helper].load;
    return PlayPiece(
      quick: true,
      face: helper == null
          ? PlayTone.plain
          : PlayTheme.of(context).face(run.round),
      look: !run.reviewing
          ? PieceLook.idle
          : fine
          ? PieceLook.right
          : PieceLook.wrong,
      label: copy.resourcePlannerDoor(
        index + 1,
        keyName(copy, key),
        helper == null ? copy.resourcePlannerNobody : helperName(copy, helper),
      ),
      onTap: onTap,
      steady: true,
      content: (look, ink) => LayoutBuilder(
        builder: (context, box) {
          final side = math.min(box.maxHeight * .62, box.maxWidth * .23);
          return PieceSeal(
            look: look,
            shrink: false,
            child: Padding(
              padding: EdgeInsetsDirectional.only(
                end: look == PieceLook.idle ? 0 : 22,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  // The verdict turns the piece over; the key stays readable.
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: PlayTone.plain,
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(2),
                      child: RushToken(RushCategory.values[key], size: side),
                    ),
                  ),
                  Icon(
                    Icons.arrow_forward_rounded,
                    color: ink,
                    size: side * .7,
                  ),
                  SizedBox(
                    width: side * 1.5,
                    child: helper == null
                        ? FigureText('?', ink, size: side)
                        : FittedBox(
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.person_rounded,
                                  color: ink,
                                  size: side * .8,
                                ),
                                Text(
                                  '${helper + 1}',
                                  textScaler: TextScaler.noScaling,
                                  style: playText(
                                    context,
                                    side * .8,
                                    display: true,
                                    color: ink,
                                    height: 1.1,
                                  ),
                                ),
                              ],
                            ),
                          ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
