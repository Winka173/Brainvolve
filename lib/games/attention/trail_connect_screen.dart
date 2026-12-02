import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import 'trail_connect_rules.dart';
import 'trail_connect_session.dart';

class TrailConnectScreen extends StatelessWidget {
  const TrailConnectScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final TrailConnectStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      TrailConnectRun,
      TrailConnectSession,
      TrailConnectConflict
    >(
      initialSeed: initialSeed,
      title: copy.trailConnectTitle,
      introduction: copy.trailConnectIntro,
      resultTitle: copy.trailConnectResult,
      resultSummary: (copy, run) =>
          copy.trailConnectSummary(run.moves, run.mistakes),
      tierDescription: (index) {
        final tier = TrailConnectTier.values[index];
        return copy.trailConnectScope(tier.rounds, tier.targets, tier.decoys);
      },
      practice: () => TrailConnectRun(TrailConnectDeck.practice()),
      buildBoard: _board,
      actions: (
        active: store.activeTrailConnect,
        latest: store.latestTrailConnect,
        start: (seed, tier) => store.startTrailConnect(
          seed: seed,
          tier: TrailConnectTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveTrailConnect(session, action, activeMs: elapsed),
        saveTime: store.saveTrailConnectTime,
        discard: store.discardTrailConnect,
      ),
    );
  }
}

List<Widget> _board(
  BuildContext context,
  TrailConnectRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final puzzle = run.board;
  final last = _label(puzzle.nodes[puzzle.path.last]!);
  final path = run.path;
  return [
    ChoiceHeading(
      puzzle.tier.alternating
          ? copy.trailConnectAlternating(last)
          : copy.trailConnectNumeric(last),
    ),
    const SizedBox(height: 8),
    Text(copy.trailConnectProgress(path.length, puzzle.path.length)),
    const SizedBox(height: 10),
    _TrailBoard(run: run, act: act),
    const SizedBox(height: 10),
    if (run.reviewing)
      Text(copy.trailConnectReview(run.roundMistakes))
    else if (run.wrong case final wrong?)
      Text(copy.trailConnectWrong(_label(puzzle.nodes[wrong]!))),
    if (path.isNotEmpty)
      Text(copy.trailConnectLast(_label(puzzle.nodes[path.last]!))),
  ];
}

class _TrailBoard extends StatelessWidget {
  const _TrailBoard({required this.run, required this.act});

  final TrailConnectRun run;
  final ValueChanged<String>? act;

  @override
  Widget build(BuildContext context) {
    final board = run.board;
    final side = board.tier.side;
    final path = run.path;
    final nodes = board.nodes.entries.toList()
      ..sort((a, b) => a.key.compareTo(b.key));
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 450),
        child: AspectRatio(
          aspectRatio: 1,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: colors.surfaceContainerLow,
              border: Border.all(color: colors.outlineVariant),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Padding(
              padding: const EdgeInsets.all(4),
              child: LayoutBuilder(
                builder: (context, limits) {
                  final step = limits.maxWidth / side;
                  return Stack(
                    children: [
                      Positioned.fill(
                        child: CustomPaint(
                          painter: _Links(
                            side: side,
                            path: path,
                            line: colors.primary,
                            dot: colors.outlineVariant,
                          ),
                        ),
                      ),
                      for (final MapEntry(key: cell, value: label) in nodes)
                        Positioned(
                          left: (cell % side) * step,
                          top: (cell ~/ side) * step,
                          width: step,
                          height: step,
                          child: _Node(
                            cell: cell,
                            label: label,
                            run: run,
                            act: act,
                          ),
                        ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Node extends StatelessWidget {
  const _Node({
    required this.cell,
    required this.label,
    required this.run,
    required this.act,
  });

  final int cell;
  final TrailLabel label;
  final TrailConnectRun run;
  final ValueChanged<String>? act;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final action = TrailConnectRun.select(cell);
    final linked = run.linked(cell);
    final wrong = run.rejected(cell);
    final enabled = !run.reviewing && run.canApply(action) && act != null;
    final background = switch ((linked, wrong)) {
      (true, _) => colors.primaryContainer,
      (_, true) => colors.errorContainer,
      _ => colors.surfaceContainerLowest,
    };
    final ink = switch ((linked, wrong)) {
      (true, _) => colors.onPrimaryContainer,
      (_, true) => colors.onErrorContainer,
      _ => colors.onSurface,
    };
    final outline = switch ((linked, wrong)) {
      (true, _) => colors.primary,
      (_, true) => colors.error,
      _ => colors.outline,
    };
    final name = _label(label);
    final hint = linked
        ? copy.trailConnectNodeLinked(name)
        : wrong
        ? copy.trailConnectNodeRejected(name)
        : copy.trailConnectNode(name);
    return Padding(
      padding: const EdgeInsets.all(2),
      child: Tooltip(
        message: hint,
        excludeFromSemantics: true,
        child: OutlinedButton(
          onPressed: enabled ? () => act!(action) : null,
          style: OutlinedButton.styleFrom(
            padding: const EdgeInsets.all(5),
            minimumSize: Size.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            foregroundColor: ink,
            disabledForegroundColor: ink,
            backgroundColor: background,
            disabledBackgroundColor: background,
            side: BorderSide(color: outline, width: linked || wrong ? 2 : 1),
            shape: const CircleBorder(),
          ),
          child: Semantics(
            label: hint,
            excludeSemantics: true,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                name,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Links extends CustomPainter {
  const _Links({
    required this.side,
    required this.path,
    required this.line,
    required this.dot,
  });

  final int side;
  final List<int> path;
  final Color line;
  final Color dot;

  @override
  void paint(Canvas canvas, Size size) {
    final step = size.width / side;
    Offset center(int cell) =>
        Offset((cell % side + 0.5) * step, (cell ~/ side + 0.5) * step);
    final marker = Paint()..color = dot;
    for (var cell = 0; cell < side * side; cell++) {
      canvas.drawCircle(center(cell), 2, marker);
    }
    if (path.length < 2) return;
    final stroke = Paint()
      ..color = line
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    for (var index = 1; index < path.length; index++) {
      canvas.drawLine(center(path[index - 1]), center(path[index]), stroke);
    }
  }

  @override
  bool shouldRepaint(_Links previous) =>
      previous.side != side ||
      previous.line != line ||
      previous.dot != dot ||
      !listEquals(previous.path, path);
}

String _label(TrailLabel label) =>
    label.letter ? String.fromCharCode(64 + label.ordinal) : '${label.ordinal}';
