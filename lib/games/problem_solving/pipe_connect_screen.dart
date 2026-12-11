import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/buffered_round_input.dart';
import '../framework/choice_training_screen.dart';
import 'pipe_connect_rules.dart';
import 'pipe_connect_session.dart';

class PipeConnectScreen extends StatelessWidget {
  const PipeConnectScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final PipeConnectStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      PipeConnectRun,
      PipeConnectSession,
      PipeConnectConflict
    >(
      initialSeed: initialSeed,
      title: copy.pipeConnectTitle,
      introduction: copy.pipeConnectIntro,
      resultTitle: copy.pipeConnectResult,
      resultSummary: (copy, run) =>
          copy.pipeConnectSummary(run.totalCorrect, run.roundCount),
      tierDescription: (index) {
        final tier = PipeConnectTier.values[index];
        return copy.pipeConnectScope(tier.rounds, tier.size);
      },
      practice: () => PipeConnectRun(PipeConnectDeck.practice()),
      buildBoard: (context, run, act) => [
        BufferedRoundInput(
          key: ValueKey(run.round),
          run: run,
          send: act,
          builder: (context, submit) => _PipeBoard(run, submit),
        ),
      ],
      actions: (
        active: store.activePipeConnect,
        latest: store.latestPipeConnect,
        start: (seed, tier) => store.startPipeConnect(
          seed: seed,
          tier: PipeConnectTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.savePipeConnect(session, action, activeMs: elapsed),
        saveTime: store.savePipeConnectTime,
        discard: store.discardPipeConnect,
      ),
    );
  }
}

/// The openings of a tile in reading order, for screen readers.
String openings(AppLocalizations copy, Pipe pipe) => [
  if (pipe & north != 0) copy.pipeConnectNorth,
  if (pipe & east != 0) copy.pipeConnectEast,
  if (pipe & south != 0) copy.pipeConnectSouth,
  if (pipe & west != 0) copy.pipeConnectWest,
].join(', ');

class _PipeBoard extends StatelessWidget {
  const _PipeBoard(this.run, this.submit);

  final PipeConnectRun run;
  final ValueChanged<String> submit;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final n = run.puzzle.size;
    final flowing = run.flowing;
    VoidCallback? perform(String action) =>
        run.canApply(action) ? () => submit(action) : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ChoiceHeading(
          !run.reviewing
              ? copy.pipeConnectPrompt
              : run.correct
              ? copy.pipeConnectCorrect
              : copy.pipeConnectIncorrect,
        ),
        const SizedBox(height: 4),
        Text(copy.pipeConnectFlow(flowing.length, n * n)),
        const SizedBox(height: 8),
        Center(
          child: Column(
            children: [
              for (var r = 0; r < n; r++)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (var c = 0; c < n; c++)
                      _PipeButton(
                        pipe: run.pipes[r * n + c],
                        source: r == 0 && c == 0,
                        flowing: flowing.contains(r * n + c),
                        label: copy.pipeConnectCell(
                          r + 1,
                          c + 1,
                          openings(copy, run.pipes[r * n + c]),
                          flowing.contains(r * n + c)
                              ? copy.pipeConnectJoined
                              : copy.pipeConnectApart,
                        ),
                        onPressed: run.reviewing
                            ? null
                            : perform(PipeConnectRun.turnAction(r * n + c)),
                        colors: colors,
                      ),
                  ],
                ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        if (!run.reviewing) ...[
          Text(copy.pipeConnectHelp),
          if (run.exhausted) Text(copy.spatialGridLimit),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton(
              onPressed: perform(PipeConnectRun.resetAction),
              child: Text(copy.pipeConnectReset),
            ),
          ),
          FilledButton(
            onPressed: perform(PipeConnectRun.checkAction),
            child: Text(copy.pipeConnectCheck),
          ),
        ],
      ],
    );
  }
}

class _PipeButton extends StatelessWidget {
  const _PipeButton({
    required this.pipe,
    required this.source,
    required this.flowing,
    required this.label,
    required this.onPressed,
    required this.colors,
  });

  final Pipe pipe;
  final bool source;
  final bool flowing;
  final String label;
  final VoidCallback? onPressed;
  final ColorScheme colors;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(1),
    child: SizedBox.square(
      dimension: 50,
      child: OutlinedButton(
        style: OutlinedButton.styleFrom(
          padding: EdgeInsets.zero,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
          side: BorderSide(color: colors.outlineVariant),
        ),
        onPressed: onPressed,
        child: Semantics(
          excludeSemantics: true,
          label: label,
          child: CustomPaint(
            size: const Size.square(48),
            painter: _PipePainter(pipe, source, flowing, colors),
          ),
        ),
      ),
    ),
  );
}

class _PipePainter extends CustomPainter {
  _PipePainter(this.pipe, this.source, this.flowing, this.colors);

  final Pipe pipe;
  final bool source;
  final bool flowing;
  final ColorScheme colors;

  @override
  void paint(Canvas canvas, Size size) {
    final centre = size.center(Offset.zero);
    final paint = Paint()
      ..color = flowing ? colors.primary : colors.outline
      ..strokeWidth = flowing ? 9 : 7
      ..strokeCap = StrokeCap.square;
    for (final (side, end) in [
      (north, Offset(centre.dx, 0)),
      (east, Offset(size.width, centre.dy)),
      (south, Offset(centre.dx, size.height)),
      (west, Offset(0, centre.dy)),
    ]) {
      if (pipe & side != 0) canvas.drawLine(centre, end, paint);
    }
    canvas.drawCircle(
      centre,
      source ? 9 : 5,
      paint..style = PaintingStyle.fill,
    );
    if (source) {
      canvas.drawCircle(centre, 4, Paint()..color = colors.surface);
    }
  }

  @override
  bool shouldRepaint(_PipePainter oldDelegate) =>
      oldDelegate.pipe != pipe ||
      oldDelegate.flowing != flowing ||
      oldDelegate.colors != colors;
}
