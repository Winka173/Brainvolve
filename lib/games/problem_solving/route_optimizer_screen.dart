import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import '../framework/play/play.dart';
import 'machine_round.dart';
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
      playRound: _play,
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

PlayRound _play(
  BuildContext context,
  RouteOptimizerRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final map = run.map;
  return machineRound(
    context,
    run: run,
    act: act,
    prompt: map.via == null
        ? copy.routeOptimizerPrompt
        : copy.routeOptimizerPromptVia(placeName(map.via!)),
    solved: copy.routeOptimizerCorrect(map.optimum),
    failed: copy.routeOptimizerIncorrect(run.spent, map.optimum),
    note: copy.routeOptimizerStatus(
      run.route.map(placeName).join(' - '),
      run.spent,
    ),
    help: copy.routeOptimizerHelp,
    exhausted: run.exhausted,
    check: (copy.routeOptimizerCheck, RouteOptimizerRun.checkAction),
    quiet: [(copy.routeOptimizerClear, RouteOptimizerRun.clearAction)],
    minBoard: 320,
    board: (send, press) => PlayScene(
      most: 520,
      painter: (size, tone) =>
          _RoadPainter(run, tone, playText(context, 21, display: true)),
      spots: (size) {
        final side = _RoadPainter.place(size);
        return [
          for (var place = 0; place < map.places.length; place++)
            SceneSpot(
              at: Rect.fromCenter(
                center: _RoadPainter.at(size, map.places[place]),
                width: side,
                height: side,
              ),
              radius: side / 2,
              label: placeText(copy, run, place),
              selected: run.route.contains(place),
              onTap: press(RouteOptimizerRun.placeAction(place)),
              child: _Place(run: run, place: place),
            ),
        ];
      },
    ),
  );
}

/// A place on the map: start and goal carry their sign, the checkpoint a
/// star, and places on the route are lit.
class _Place extends StatelessWidget {
  const _Place({required this.run, required this.place});

  final RouteOptimizerRun run;
  final int place;

  @override
  Widget build(BuildContext context) {
    final map = run.map;
    final on = run.route.contains(place);
    final sign = place == map.start
        ? Icons.home_rounded
        : place == map.goal
        ? Icons.flag_rounded
        : place == map.via
        ? Icons.star_rounded
        : null;
    final ink = run.reviewing && on ? PlayTone.onVerdict : PlayTone.onFace;
    return LayoutBuilder(
      builder: (context, box) => SceneSlab(
        round: true,
        face: !on
            ? PlayTone.plain
            : !run.reviewing
            ? PlayTone.lit
            : run.correct
            ? PlayTone.right
            : PlayTone.wrong,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (sign != null) Icon(sign, color: ink, size: box.maxWidth * .4),
            Text(
              placeName(place),
              textScaler: TextScaler.noScaling,
              style: playText(
                context,
                box.maxWidth * (sign == null ? .42 : .3),
                display: true,
                color: ink,
                height: 1.05,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The roads with what they cost; the route is a thick lit road.
class _RoadPainter extends CustomPainter {
  const _RoadPainter(this.run, this.tone, this.style);

  final RouteOptimizerRun run;
  final PlayTone tone;
  final TextStyle style;

  static double place(Size size) => (size.width * .19).clamp(50, 84);

  static Offset at(Size size, (int, int) cell) {
    final edge = place(size) / 2 + 4;
    return Offset(
      edge + cell.$2 * (size.width - edge * 2) / 2,
      edge + cell.$1 * (size.height - edge * 2) / 2,
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    final map = run.map, route = run.route;
    bool used(int a, int b) {
      for (var i = 1; i < route.length; i++) {
        if ({route[i - 1], route[i]}.containsAll([a, b])) return true;
      }
      return false;
    }

    for (final road in map.roads) {
      final on = used(road.a, road.b);
      final a = at(size, map.places[road.a]), b = at(size, map.places[road.b]);
      if (on) {
        canvas.drawLine(
          a,
          b,
          Paint()
            ..color = tone.ink
            ..strokeWidth = 15,
        );
      }
      canvas.drawLine(
        a,
        b,
        Paint()
          ..color = on ? PlayTone.lit : tone.ink.withValues(alpha: .38)
          ..strokeWidth = on ? 9 : 5,
      );
    }
    for (final road in map.roads) {
      final a = at(size, map.places[road.a]), b = at(size, map.places[road.b]);
      paintLabel(
        canvas,
        (a + b) / 2,
        '${road.cost}',
        style.copyWith(color: tone.ink, height: 1.05),
        plate: tone.ground,
      );
    }
  }

  @override
  bool shouldRepaint(_RoadPainter old) => true;
}
