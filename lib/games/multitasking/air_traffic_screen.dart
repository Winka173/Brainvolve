import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/buffered_round_input.dart';
import '../framework/choice_training_screen.dart';
import 'air_traffic_rules.dart';
import 'air_traffic_session.dart';

class AirTrafficScreen extends StatelessWidget {
  const AirTrafficScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final AirTrafficStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      AirTrafficRun,
      AirTrafficSession,
      AirTrafficConflict
    >(
      initialSeed: initialSeed,
      title: copy.airTrafficTitle,
      introduction: copy.airTrafficIntro,
      resultTitle: copy.airTrafficResult,
      resultSummary: (copy, run) =>
          copy.airTrafficSummary(run.totalCorrect, run.roundCount),
      tierDescription: (index) {
        final tier = AirTrafficTier.values[index];
        return copy.airTrafficScope(tier.rounds, tier.planes, tier.maxHold);
      },
      practice: () => AirTrafficRun(AirTrafficDeck.practice()),
      buildBoard: (context, run, act) => [
        BufferedRoundInput(
          key: ValueKey(run.round),
          run: run,
          send: act,
          builder: (context, submit) => _AirBoard(run, submit),
        ),
      ],
      actions: (
        active: store.activeAirTraffic,
        latest: store.latestAirTraffic,
        start: (seed, tier) => store.startAirTraffic(
          seed: seed,
          tier: AirTrafficTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveAirTraffic(session, action, activeMs: elapsed),
        saveTime: store.saveAirTrafficTime,
        discard: store.discardAirTraffic,
      ),
    );
  }
}

String planeName(int i) => String.fromCharCode(65 + i);

List<String> headingNames(AppLocalizations copy) => [
  copy.directionRushUp,
  copy.directionRushRight,
  copy.directionRushDown,
  copy.directionRushLeft,
];

class _AirBoard extends StatelessWidget {
  const _AirBoard(this.run, this.submit);

  final AirTrafficRun run;
  final ValueChanged<String> submit;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final space = run.space;
    final names = headingNames(copy);
    final conflict = run.conflict;
    VoidCallback? perform(String action) =>
        run.canApply(action) ? () => submit(action) : null;
    final status = conflict == null
        ? copy.airTrafficClear
        : copy.airTrafficConflictAt(
            planeName(conflict.a),
            planeName(conflict.b),
            conflict.tick,
            conflict.cell.$1 + 1,
            conflict.cell.$2 + 1,
          );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ChoiceHeading(
          !run.reviewing
              ? copy.airTrafficPrompt
              : run.correct
              ? copy.airTrafficCorrect
              : copy.airTrafficIncorrect,
        ),
        const SizedBox(height: 4),
        Semantics(liveRegion: true, child: Text(status)),
        const SizedBox(height: 8),
        Center(
          child: ExcludeSemantics(
            child: SizedBox.square(
              dimension: 252,
              child: !run.reviewing
                  ? CustomPaint(painter: _AirPainter(run, colors))
                  : TweenAnimationBuilder<double>(
                      // Replays the release tick by tick after checking.
                      tween: Tween(
                        begin: 0,
                        end: (run.space.maxHold + run.space.size + 1)
                            .toDouble(),
                      ),
                      duration: MediaQuery.of(context).disableAnimations
                          ? Duration.zero
                          : Duration(
                              milliseconds:
                                  300 *
                                  (run.space.maxHold + run.space.size + 1),
                            ),
                      builder: (context, value, _) => CustomPaint(
                        painter: _AirPainter(run, colors, tick: value.floor()),
                      ),
                    ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        for (final (i, plane) in space.planes.indexed)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: OutlinedButton(
              style: OutlinedButton.styleFrom(
                alignment: AlignmentDirectional.centerStart,
                minimumSize: const Size(0, 40),
              ),
              onPressed: run.reviewing
                  ? null
                  : perform(AirTrafficRun.holdAction(i)),
              child: Text(
                copy.airTrafficPlane(
                  planeName(i),
                  plane.start.$1 + 1,
                  plane.start.$2 + 1,
                  names[plane.heading],
                  run.holds[i],
                ),
              ),
            ),
          ),
        if (!run.reviewing) ...[
          Text(copy.airTrafficHelp(space.maxHold)),
          if (run.exhausted) Text(copy.spatialGridLimit),
          const SizedBox(height: 6),
          FilledButton(
            onPressed: perform(AirTrafficRun.checkAction),
            child: Text(copy.airTrafficCheck),
          ),
        ],
      ],
    );
  }
}

class _AirPainter extends CustomPainter {
  _AirPainter(this.run, this.colors, {this.tick});

  final AirTrafficRun run;
  final ColorScheme colors;

  /// During the replay, aircraft are drawn where they are at this tick.
  final int? tick;

  @override
  void paint(Canvas canvas, Size size) {
    final space = run.space;
    final unit = size.width / space.size;
    Offset centre((int, int) cell) =>
        Offset((cell.$2 + .5) * unit, (cell.$1 + .5) * unit);
    final grid = Paint()
      ..color = colors.outlineVariant
      ..style = PaintingStyle.stroke;
    for (var i = 0; i <= space.size; i++) {
      canvas.drawLine(Offset(i * unit, 0), Offset(i * unit, size.height), grid);
      canvas.drawLine(Offset(0, i * unit), Offset(size.width, i * unit), grid);
    }
    final conflict = run.conflict;
    if (conflict != null) {
      canvas.drawCircle(
        centre(conflict.cell),
        unit * .45,
        Paint()..color = colors.errorContainer,
      );
    }
    final palette = [
      colors.primary,
      colors.tertiary,
      colors.secondary,
      colors.error,
      colors.outline,
    ];
    for (final (i, plane) in space.planes.indexed) {
      final path = plane.path(space.size);
      final paint = Paint()
        ..color = palette[i % palette.length].withValues(alpha: .6)
        ..strokeWidth = 4;
      canvas.drawLine(centre(path.first), centre(path.last), paint);
      final text = TextPainter(
        text: TextSpan(
          text: '${planeName(i)}${run.holds[i] > 0 ? '+${run.holds[i]}' : ''}',
          style: TextStyle(
            color: colors.onPrimary,
            fontWeight: FontWeight.bold,
            fontSize: 12,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final at = tick == null ? path.first : space.at(i, tick!, run.holds);
      if (at == null) continue;
      canvas.drawCircle(
        centre(at),
        unit * .38,
        Paint()..color = palette[i % palette.length],
      );
      text.paint(canvas, centre(at) - Offset(text.width / 2, text.height / 2));
    }
  }

  @override
  bool shouldRepaint(_AirPainter oldDelegate) => true;
}
