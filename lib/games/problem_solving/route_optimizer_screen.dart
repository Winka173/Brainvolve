import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/buffered_round_input.dart';
import '../framework/choice_training_screen.dart';
import 'route_optimizer_rules.dart';
import 'route_optimizer_session.dart';

class RouteOptimizerScreen extends StatelessWidget {
  const RouteOptimizerScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final RouteOptimizerStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      RouteOptimizerRun,
      RouteOptimizerSession,
      RouteOptimizerConflict
    >(
      initialSeed: initialSeed,
      title: copy.routeOptimizerTitle,
      introduction: copy.routeOptimizerIntro,
      resultTitle: copy.routeOptimizerResult,
      resultSummary: (copy, run) =>
          copy.routeOptimizerSummary(run.totalCorrect, run.roundCount),
      tierDescription: (index) {
        final tier = RouteOptimizerTier.values[index];
        return tier.checkpoint
            ? copy.routeOptimizerScopeVia(tier.rounds, tier.nodes)
            : copy.routeOptimizerScope(tier.rounds, tier.nodes);
      },
      practice: () => RouteOptimizerRun(RouteOptimizerDeck.practice()),
      buildBoard: (context, run, act) => [
        BufferedRoundInput(
          key: ValueKey(run.round),
          run: run,
          send: act,
          builder: (context, submit) => _RouteBoard(run, submit),
        ),
      ],
      actions: (
        active: store.activeRouteOptimizer,
        latest: store.latestRouteOptimizer,
        start: (seed, tier) => store.startRouteOptimizer(
          seed: seed,
          tier: RouteOptimizerTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveRouteOptimizer(session, action, activeMs: elapsed),
        saveTime: store.saveRouteOptimizerTime,
        discard: store.discardRouteOptimizer,
      ),
    );
  }
}

String placeName(int place) => String.fromCharCode(65 + place);

String placeText(AppLocalizations copy, RouteOptimizerRun run, int place) {
  final map = run.map;
  final roads = [
    for (final n in map.neighbours(place))
      copy.routeOptimizerRoad(placeName(n), map.cost(place, n)!),
  ].join(', ');
  final role = [
    if (place == map.start) copy.routeOptimizerStart,
    if (place == map.goal) copy.routeOptimizerGoal,
    if (place == map.via) copy.routeOptimizerCheckpoint,
    if (run.route.contains(place)) copy.routeOptimizerOnRoute,
  ].join(', ');
  return copy.routeOptimizerPlace(
    placeName(place),
    role.isEmpty ? copy.routeOptimizerPlain : role,
    roads,
  );
}

class _RouteBoard extends StatelessWidget {
  const _RouteBoard(this.run, this.submit);

  final RouteOptimizerRun run;
  final ValueChanged<String> submit;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final map = run.map;
    VoidCallback? perform(String action) =>
        run.canApply(action) ? () => submit(action) : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ChoiceHeading(
          !run.reviewing
              ? (map.via == null
                    ? copy.routeOptimizerPrompt
                    : copy.routeOptimizerPromptVia(placeName(map.via!)))
              : run.correct
              ? copy.routeOptimizerCorrect(map.optimum)
              : copy.routeOptimizerIncorrect(run.spent, map.optimum),
        ),
        const SizedBox(height: 4),
        Text(
          copy.routeOptimizerStatus(
            run.route.map(placeName).join(' - '),
            run.spent,
          ),
        ),
        const SizedBox(height: 8),
        Center(
          child: ExcludeSemantics(
            child: SizedBox.square(
              dimension: 260,
              child: CustomPaint(painter: _MapPainter(run, colors)),
            ),
          ),
        ),
        const SizedBox(height: 8),
        if (!run.reviewing) ...[
          for (var place = 0; place < map.places.length; place++)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(
                  alignment: AlignmentDirectional.centerStart,
                  minimumSize: const Size(0, 40),
                ),
                onPressed: perform(RouteOptimizerRun.placeAction(place)),
                child: Semantics(
                  excludeSemantics: true,
                  label: placeText(copy, run, place),
                  child: Text(placeText(copy, run, place)),
                ),
              ),
            ),
          Text(copy.routeOptimizerHelp),
          if (run.exhausted) Text(copy.spatialGridLimit),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton(
              onPressed: perform(RouteOptimizerRun.clearAction),
              child: Text(copy.routeOptimizerClear),
            ),
          ),
          FilledButton(
            onPressed: perform(RouteOptimizerRun.checkAction),
            child: Text(copy.routeOptimizerCheck),
          ),
        ],
      ],
    );
  }
}

class _MapPainter extends CustomPainter {
  _MapPainter(this.run, this.colors);

  final RouteOptimizerRun run;
  final ColorScheme colors;

  @override
  void paint(Canvas canvas, Size size) {
    final map = run.map;
    Offset at(int place) {
      final (r, c) = map.places[place];
      return Offset(
        40 + c * (size.width - 80) / 2,
        40 + r * (size.height - 80) / 2,
      );
    }

    final route = run.route;
    bool onRoute(int a, int b) {
      for (var i = 1; i < route.length; i++) {
        if ({route[i - 1], route[i]}.containsAll([a, b])) return true;
      }
      return false;
    }

    for (final road in map.roads) {
      final used = onRoute(road.a, road.b);
      canvas.drawLine(
        at(road.a),
        at(road.b),
        Paint()
          ..color = used ? colors.primary : colors.outlineVariant
          ..strokeWidth = used ? 6 : 3,
      );
      final label = TextPainter(
        text: TextSpan(
          text: '${road.cost}',
          style: TextStyle(
            color: colors.onSurface,
            fontWeight: FontWeight.bold,
            fontSize: 14,
            backgroundColor: colors.surface,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final mid = (at(road.a) + at(road.b)) / 2;
      label.paint(canvas, mid - Offset(label.width / 2, label.height / 2));
    }
    for (var place = 0; place < map.places.length; place++) {
      final centre = at(place);
      final special = place == map.start || place == map.goal;
      canvas.drawCircle(
        centre,
        17,
        Paint()
          ..color = route.contains(place)
              ? colors.primaryContainer
              : colors.surfaceContainerHighest,
      );
      canvas.drawCircle(
        centre,
        17,
        Paint()
          ..color = place == map.via
              ? colors.tertiary
              : special
              ? colors.primary
              : colors.outline
          ..style = PaintingStyle.stroke
          ..strokeWidth = special || place == map.via ? 4 : 1.5,
      );
      final name = TextPainter(
        text: TextSpan(
          text: placeName(place),
          style: TextStyle(
            color: colors.onSurface,
            fontWeight: FontWeight.bold,
            fontSize: 15,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      name.paint(canvas, centre - Offset(name.width / 2, name.height / 2));
    }
  }

  @override
  bool shouldRepaint(_MapPainter oldDelegate) => true;
}
