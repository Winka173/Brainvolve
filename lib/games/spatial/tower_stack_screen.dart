import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import 'tower_stack_rules.dart';
import 'tower_stack_session.dart';

class TowerStackScreen extends StatelessWidget {
  const TowerStackScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final TowerStackStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      TowerStackRun,
      TowerStackSession,
      TowerStackConflict
    >(
      initialSeed: initialSeed,
      title: copy.towerStackTitle,
      introduction: copy.towerStackIntro,
      resultTitle: copy.towerStackResult,
      resultSummary: (copy, run) =>
          copy.towerStackSummary(run.height, run.perfectDrops),
      tierDescription: (index) =>
          copy.towerStackScope(TowerStackTier.values[index].target),
      practice: () => TowerStackRun(TowerStackDeck.practice()),
      buildBoard: (context, run, act) => [
        _Tower(key: ValueKey('tower-${run.height}'), run: run, act: act),
      ],
      actions: (
        active: store.activeTowerStack,
        latest: store.latestTowerStack,
        start: (seed, tier) => store.startTowerStack(
          seed: seed,
          tier: TowerStackTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveTowerStack(session, action, activeMs: elapsed),
        saveTime: store.saveTowerStackTime,
        discard: store.discardTowerStack,
      ),
    );
  }
}

/// The sliding block moves back and forth until tapped. A fresh widget per
/// height restarts the slide.
class _Tower extends StatefulWidget {
  const _Tower({super.key, required this.run, required this.act});

  final TowerStackRun run;
  final ValueChanged<String>? act;

  @override
  State<_Tower> createState() => _TowerState();
}

class _TowerState extends State<_Tower> with SingleTickerProviderStateMixin {
  late final _slide = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: widget.run.deck.tier.sweepMs),
  );

  int get _range => TowerStackDeck.width - widget.run.nextWidth;

  /// The sliding block's left edge now.
  int get _left {
    final t = widget.run.nextFromLeft ? _slide.value : 1 - _slide.value;
    return (t * _range).round();
  }

  @override
  void initState() {
    super.initState();
    if (!widget.run.reviewing && widget.act != null) {
      _slide.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _slide.dispose();
    super.dispose();
  }

  void _drop() {
    final act = widget.act;
    final action = TowerStackRun.dropAction(_left);
    if (act == null || !widget.run.canApply(action)) return;
    _slide.stop();
    HapticFeedback.lightImpact();
    act(action);
  }

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final run = widget.run;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          liveRegion: true,
          child: ChoiceHeading(
            run.reviewing
                ? (run.correct
                      ? copy.towerStackDone(run.height)
                      : copy.towerStackMissed(run.height))
                : copy.towerStackStatus(run.height, run.deck.tier.target),
          ),
        ),
        const SizedBox(height: 12),
        Semantics(
          button: !run.reviewing,
          label: copy.towerStackBoard(run.height, run.nextWidth),
          onTap: run.reviewing ? null : _drop,
          excludeSemantics: true,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (_) => _drop(),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final w = math.min(constraints.maxWidth, 360.0);
                final unit = w / TowerStackDeck.width;
                const blockH = 18.0;
                final shown = run.blocks.length > 12
                    ? run.blocks.sublist(run.blocks.length - 12)
                    : run.blocks;
                final h = blockH * (shown.length + 3);
                return Center(
                  child: SizedBox(
                    width: w,
                    height: h,
                    child: AnimatedBuilder(
                      animation: _slide,
                      builder: (context, _) => Stack(
                        children: [
                          for (final (i, b) in shown.indexed)
                            Positioned(
                              left: b.left * unit,
                              width: b.width * unit,
                              bottom: i * blockH,
                              height: blockH - 2,
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  color: HSLColor.fromAHSL(
                                    1,
                                    (200 +
                                            25.0 *
                                                (run.blocks.length -
                                                    shown.length +
                                                    i)) %
                                        360,
                                    .6,
                                    .55,
                                  ).toColor(),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                              ),
                            ),
                          if (!run.reviewing)
                            Positioned(
                              left: _left * unit,
                              width: run.nextWidth * unit,
                              bottom: (shown.length + 1) * blockH,
                              height: blockH - 2,
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  color: scheme.primary,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        if (!run.reviewing) ...[
          const SizedBox(height: 12),
          FilledButton(onPressed: _drop, child: Text(copy.towerStackDrop)),
        ],
      ],
    );
  }
}
