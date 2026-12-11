import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/buffered_round_input.dart';
import '../framework/choice_training_screen.dart';
import 'bridge_builder_rules.dart';
import 'bridge_builder_session.dart';

class BridgeBuilderScreen extends StatelessWidget {
  const BridgeBuilderScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final BridgeBuilderStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      BridgeBuilderRun,
      BridgeBuilderSession,
      BridgeBuilderConflict
    >(
      initialSeed: initialSeed,
      title: copy.bridgeBuilderTitle,
      introduction: copy.bridgeBuilderIntro,
      resultTitle: copy.bridgeBuilderResult,
      resultSummary: (copy, run) =>
          copy.pipeConnectSummary(run.totalCorrect, run.roundCount),
      tierDescription: (index) {
        final tier = BridgeBuilderTier.values[index];
        return copy.bridgeBuilderScope(tier.rounds, tier.islands, tier.size);
      },
      practice: () => BridgeBuilderRun(BridgeBuilderDeck.practice()),
      buildBoard: (context, run, act) => [
        BufferedRoundInput(
          key: ValueKey(run.round),
          run: run,
          send: act,
          builder: (context, submit) => _BridgeBoard(run, submit),
        ),
      ],
      actions: (
        active: store.activeBridgeBuilder,
        latest: store.latestBridgeBuilder,
        start: (seed, tier) => store.startBridgeBuilder(
          seed: seed,
          tier: BridgeBuilderTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveBridgeBuilder(session, action, activeMs: elapsed),
        saveTime: store.saveBridgeBuilderTime,
        discard: store.discardBridgeBuilder,
      ),
    );
  }
}

String islandName(int island) => String.fromCharCode(65 + island);

class _BridgeBoard extends StatelessWidget {
  const _BridgeBoard(this.run, this.submit);

  final BridgeBuilderRun run;
  final ValueChanged<String> submit;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final map = run.map;
    VoidCallback? perform(String action) =>
        run.canApply(action) ? () => submit(action) : null;
    final islands = [
      for (final (i, (r, c)) in map.islands.indexed)
        copy.bridgeBuilderIsland(
          islandName(i),
          r + 1,
          c + 1,
          map.needs[i],
          run.degree(i),
        ),
    ].join('; ');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ChoiceHeading(
          !run.reviewing
              ? copy.bridgeBuilderPrompt
              : run.correct
              ? copy.bridgeBuilderCorrect
              : copy.bridgeBuilderIncorrect,
        ),
        const SizedBox(height: 8),
        Center(
          child: Semantics(
            container: true,
            label: islands,
            excludeSemantics: true,
            child: SizedBox.square(
              dimension: 266,
              child: CustomPaint(painter: _BridgePainter(run, colors)),
            ),
          ),
        ),
        const SizedBox(height: 8),
        if (!run.reviewing) ...[
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final (k, link) in map.links.indexed)
                OutlinedButton(
                  onPressed: perform(BridgeBuilderRun.linkAction(k)),
                  child: Text(
                    copy.bridgeBuilderLink(
                      islandName(link.a),
                      islandName(link.b),
                      run.counts[k],
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(copy.bridgeBuilderHelp),
          if (run.exhausted) Text(copy.spatialGridLimit),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton(
              onPressed: perform(BridgeBuilderRun.clearAction),
              child: Text(copy.bridgeBuilderClear),
            ),
          ),
          FilledButton(
            onPressed: perform(BridgeBuilderRun.checkAction),
            child: Text(copy.bridgeBuilderCheck),
          ),
        ],
      ],
    );
  }
}

class _BridgePainter extends CustomPainter {
  _BridgePainter(this.run, this.colors);

  final BridgeBuilderRun run;
  final ColorScheme colors;

  @override
  void paint(Canvas canvas, Size size) {
    final map = run.map;
    final unit = size.width / map.size;
    Offset at(int island) {
      final (r, c) = map.islands[island];
      return Offset((c + .5) * unit, (r + .5) * unit);
    }

    final line = Paint()
      ..color = colors.primary
      ..strokeWidth = 3;
    for (final (k, link) in map.links.indexed) {
      final n = run.counts[k];
      if (n == 0) continue;
      final a = at(link.a), b = at(link.b);
      final across = (a.dy - b.dy).abs() < 1;
      final offsets = n == 1 ? [0.0] : [-4.0, 4.0];
      for (final o in offsets) {
        final shift = across ? Offset(0, o) : Offset(o, 0);
        canvas.drawLine(a + shift, b + shift, line);
      }
    }
    for (var i = 0; i < map.islands.length; i++) {
      final centre = at(i);
      final done = run.degree(i) == map.needs[i];
      final over = run.degree(i) > map.needs[i];
      canvas.drawCircle(
        centre,
        unit * .36,
        Paint()
          ..color = done
              ? colors.primaryContainer
              : colors.surfaceContainerHighest,
      );
      canvas.drawCircle(
        centre,
        unit * .36,
        Paint()
          ..color = over ? colors.error : colors.outline
          ..style = PaintingStyle.stroke
          ..strokeWidth = over ? 3 : 1.5,
      );
      final text = TextPainter(
        text: TextSpan(
          text: '${islandName(i)}${map.needs[i]}',
          style: TextStyle(
            color: colors.onSurface,
            fontWeight: FontWeight.bold,
            fontSize: 13,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      text.paint(canvas, centre - Offset(text.width / 2, text.height / 2));
    }
  }

  @override
  bool shouldRepaint(_BridgePainter oldDelegate) => true;
}
