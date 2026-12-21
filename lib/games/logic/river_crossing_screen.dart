import 'package:flutter/material.dart';

import '../framework/candy_mark.dart';
import '../../core/design/motion.dart';
import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import 'river_crossing_rules.dart';
import 'river_crossing_session.dart';

class RiverCrossingScreen extends StatelessWidget {
  const RiverCrossingScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final RiverCrossingStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      RiverCrossingRun,
      RiverCrossingSession,
      RiverCrossingConflict
    >(
      initialSeed: initialSeed,
      title: copy.riverCrossingTitle,
      introduction: copy.riverCrossingIntro,
      resultTitle: copy.riverCrossingResult,
      resultSummary: (copy, run) => copy.riverCrossingCompleted(run.roundCount),
      tierDescription: (index) {
        final tier = RiverCrossingTier.values[index];
        return copy.riverCrossingScope(
          tier.rounds,
          tier.passengers,
          tier.seats,
        );
      },
      practice: () => RiverCrossingRun(RiverCrossingDeck.practice()),
      buildBoard: _board,
      actions: (
        active: store.activeRiverCrossing,
        latest: store.latestRiverCrossing,
        start: (seed, tier) => store.startRiverCrossing(
          seed: seed,
          tier: RiverCrossingTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveRiverCrossing(session, action, activeMs: elapsed),
        saveTime: store.saveRiverCrossingTime,
        discard: store.discardRiverCrossing,
      ),
    );
  }
}

List<Widget> _board(
  BuildContext context,
  RiverCrossingRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final theme = Theme.of(context);
  final colors = theme.colorScheme;
  final puzzle = run.puzzle;
  final ferryAtArrival = run.position.ferryAtArrival;
  final selecting = [
    for (var index = 0; index < puzzle.tier.passengers; index++)
      if (run.aboard(index)) index,
  ];
  final risk = run.unsafePair;
  final canCross = run.canApply(RiverCrossingRun.crossAction);
  return [
    ChoiceHeading(copy.riverCrossingMap),
    const SizedBox(height: 8),
    _Bank(arrival: false, run: run, activate: act),
    Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      // The river: blue water with a few waves; the boat sits at the bank
      // it is moored at and glides across when it sails.
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xff7dd3fc), Color(0xff0284c7)],
          ),
          borderRadius: BorderRadius.circular(12),
        ),
        child: CustomPaint(
          painter: const _Waves(),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ExcludeSemantics(
                  child: AnimatedAlign(
                    duration: Motion.of(context, MotionToken.slowSpatial),
                    curve: Curves.easeInOutCubic,
                    alignment: ferryAtArrival
                        ? Alignment.centerRight
                        : Alignment.centerLeft,
                    child: const Icon(
                      Icons.sailing_rounded,
                      size: 30,
                      color: Colors.white,
                      shadows: [
                        Shadow(color: Color(0x66000000), blurRadius: 4),
                      ],
                    ),
                  ),
                ),
                Text(
                  copy.riverCrossingFerry(
                    ferryAtArrival
                        ? copy.riverCrossingFar
                        : copy.riverCrossingNear,
                    selecting.length,
                    puzzle.tier.seats,
                  ),
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
    _Bank(arrival: true, run: run, activate: act),
    const SizedBox(height: 11),
    Text(copy.riverCrossingEffort(run.effort, puzzle.tier.minimum)),
    if (run.reviewing) ...[
      const SizedBox(height: 5),
      ChoiceHeading(copy.riverCrossingArrived(run.roundPoints)),
    ] else ...[
      if (risk != null)
        Semantics(
          liveRegion: true,
          child: Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              copy.riverCrossingUnsafe(
                _name(copy, risk.$1),
                _name(copy, risk.$2),
              ),
              style: theme.textTheme.bodyMedium?.copyWith(color: colors.error),
            ),
          ),
        ),
      const SizedBox(height: 7),
      Wrap(
        spacing: 8,
        children: [
          FilledButton(
            onPressed: act != null && canCross
                ? () => act(RiverCrossingRun.crossAction)
                : null,
            child: Text(
              selecting.isEmpty
                  ? copy.riverCrossingEmptyTrip
                  : copy.riverCrossingCross,
            ),
          ),
          TextButton(
            onPressed: act != null && run.canApply(RiverCrossingRun.undoAction)
                ? () => act(RiverCrossingRun.undoAction)
                : null,
            child: Text(copy.riverCrossingUndo),
          ),
        ],
      ),
    ],
    const SizedBox(height: 13),
    ChoiceHeading(copy.riverCrossingSafety),
    const SizedBox(height: 3),
    Text(copy.riverCrossingRule),
    for (final pair in puzzle.incompatible)
      Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Text(
          copy.riverCrossingPair(_name(copy, pair.$1), _name(copy, pair.$2)),
        ),
      ),
  ];
}

class _Bank extends StatelessWidget {
  const _Bank({
    required this.arrival,
    required this.run,
    required this.activate,
  });

  final bool arrival;
  final RiverCrossingRun run;
  final ValueChanged<String>? activate;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final supervised = arrival == run.position.ferryAtArrival;
    final here = [
      for (var index = 0; index < run.puzzle.tier.passengers; index++)
        if (run.puzzle.has(run.position.arrival, index) == arrival) index,
    ];
    final name = arrival ? copy.riverCrossingFar : copy.riverCrossingNear;
    final description = here.isEmpty
        ? copy.riverCrossingNoPassengers
        : here.map((index) => _name(copy, index)).join(', ');
    return DecoratedBox(
      // A grassy bank.
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: arrival ? Alignment.bottomCenter : Alignment.topCenter,
          end: arrival ? Alignment.topCenter : Alignment.bottomCenter,
          colors: theme.brightness == Brightness.dark
              ? const [Color(0xff14532d), Color(0xff1f3a2a)]
              : const [Color(0xffdcfce7), Color(0xffbbf7d0)],
        ),
        border: Border.all(color: const Color(0xff4ade80)),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(name, style: theme.textTheme.titleMedium),
            const SizedBox(height: 3),
            Text(copy.riverCrossingPassengers(description)),
            if (supervised && !run.reviewing)
              Padding(
                padding: const EdgeInsets.only(top: 5),
                child: Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    for (final passenger in here)
                      MergeSemantics(
                        child: Semantics(
                          checked: run.aboard(passenger),
                          child: OutlinedButton(
                            onPressed:
                                activate != null &&
                                    run.canApply(
                                      RiverCrossingRun.toggle(passenger),
                                    )
                                ? () => activate!(
                                    RiverCrossingRun.toggle(passenger),
                                  )
                                : null,
                            style: OutlinedButton.styleFrom(
                              backgroundColor: run.aboard(passenger)
                                  ? colors.primaryContainer
                                  : null,
                              minimumSize: const Size(58, 48),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Flexible(child: Text(_name(copy, passenger))),
                                if (run.aboard(passenger)) ...[
                                  const SizedBox(width: 3),
                                  const Icon(CandyIcons.check, size: 14),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

String _name(AppLocalizations copy, int passenger) => switch (passenger) {
  0 => copy.riverCrossingMoss,
  1 => copy.riverCrossingClover,
  2 => copy.riverCrossingFern,
  3 => copy.riverCrossingSage,
  4 => copy.riverCrossingBramble,
  _ => copy.riverCrossingReed,
};

class _Waves extends CustomPainter {
  const _Waves();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: .35)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    for (var row = 0; row < 3; row++) {
      final y = size.height * (.25 + row * .28);
      for (var x = (row.isEven ? 8.0 : 24.0); x < size.width - 12; x += 34) {
        final path = Path()
          ..moveTo(x, y)
          ..quadraticBezierTo(x + 4, y - 3, x + 8, y)
          ..quadraticBezierTo(x + 12, y + 3, x + 16, y);
        canvas.drawPath(path, paint);
      }
    }
  }

  @override
  bool shouldRepaint(_Waves old) => false;
}
