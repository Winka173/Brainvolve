import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import '../framework/play/play.dart';
import '../framework/recall_round.dart';
import 'dual_memory_rules.dart';
import 'dual_memory_session.dart';

class DualMemoryScreen extends StatelessWidget {
  const DualMemoryScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final DualMemoryStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      DualMemoryRun,
      DualMemorySession,
      DualMemoryConflict
    >(
      initialSeed: initialSeed,
      title: copy.dualMemoryTitle,
      introduction: copy.dualMemoryIntro,
      resultTitle: copy.dualMemoryResult,
      resultSummary: (copy, run) =>
          copy.dualMemoryCount(run.hits, run.opportunities),
      tierDescription: (index) {
        final tier = DualMemoryTier.values[index];
        return copy.dualMemoryScope(tier.rounds, tier.tags, tier.delaySeconds);
      },
      practice: () => DualMemoryRun(const DualMemoryDeck.practice()),
      playRound: _play,
      actions: (
        active: store.activeDualMemory,
        latest: store.latestDualMemory,
        start: (seed, tier) => store.startDualMemory(
          seed: seed,
          tier: DualMemoryTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveDualMemory(session, action, activeMs: elapsed),
        saveTime: store.saveDualMemoryTime,
        discard: store.discardDualMemory,
      ),
    );
  }
}

PlayRound _play(
  BuildContext context,
  DualMemoryRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final probes = run.board.probes;
  final bindings = run.board.bindings;
  final studying = run.phase == DualMemoryPhase.study;
  final study = PlayAsk(copy.dualMemoryStudy, note: copy.dualMemoryStudyHelp);
  PlayAsk ask(int index) => PlayAsk(
    copy.dualMemoryAsk(_tag(probes[index].tag)),
    note: copy.dualMemoryPrompt(index + 1, probes.length),
  );
  final asks = [study, ask(0)];
  switch (run.phase) {
    case DualMemoryPhase.study || DualMemoryPhase.delay:
      final board = RecallGrid(
        run: run,
        count: bindings.length,
        look: (index) => studying ? PieceLook.lit : PieceLook.idle,
        content: (index, look, ink) =>
            studying ? _Bound(_tag(index), bindings[index], ink) : null,
        label: (index) => studying
            ? '${copy.dualMemoryTag(_tag(index))}, '
                  '${_label(copy, bindings[index])}'
            : null,
      );
      final least = PlayGrid.least(bindings.length);
      return studying
          ? PlayRound(
              ask: study,
              asks: [
                ...asks,
                PlayAsk(copy.dualMemoryHidden, note: copy.dualMemoryWait),
              ],
              board: board,
              minBoard: least,
              action: FilledButton(
                onPressed: act == null
                    ? null
                    : () => act(DualMemoryRun.hideAction),
                child: Text(copy.dualMemoryHide),
              ),
            )
          : hiddenRound(
              context,
              duration: run.deck.delay,
              heading: copy.dualMemoryHidden,
              waiting: copy.dualMemoryWait,
              ready: copy.dualMemoryReady,
              label: copy.dualMemoryStart,
              reveal: act == null ? null : () => act(DualMemoryRun.beginAction),
              board: board,
              asks: asks,
              minBoard: least,
            );
    case DualMemoryPhase.recall:
      final options = run.current.options;
      return PlayRound(
        ask: ask(run.answers.length),
        asks: asks,
        minBoard: PlayGrid.least(options.length),
        board: RecallGrid(
          run: run,
          send: act,
          count: options.length,
          look: (index) => PieceLook.idle,
          content: (index, look, ink) => _Pair(options[index], ink),
          label: (index) => _label(copy, options[index]),
          action: (index) => '$index',
        ),
      );
    case DualMemoryPhase.review:
      final hits = copy.dualMemoryCount(run.roundHits, probes.length);
      return PlayRound(
        ask: PlayAsk(hits),
        said: saidVerdict(context, run.correct, hits),
        auto: false,
        board: RecallReview([
          for (final (index, probe) in probes.indexed)
            (
              right: probe.options[run.answers[index]] == bindings[probe.tag],
              lead: _Pair(bindings[probe.tag], PlayTone.onFace),
              title: copy.dualMemoryTag(_tag(probe.tag)),
              chosen: probe.options[run.answers[index]] == bindings[probe.tag]
                  ? null
                  : copy.dualMemorySelected(
                      _label(copy, probe.options[run.answers[index]]),
                    ),
              answer: copy.dualMemoryExpected(
                _label(copy, bindings[probe.tag]),
              ),
              reason: null,
            ),
        ]),
      );
  }
}

/// A shape with its number on it.
class _Pair extends StatelessWidget {
  const _Pair(this.binding, this.ink);

  final DualMemoryBinding binding;
  final Color ink;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final side = box.biggest.shortestSide;
      return Center(
        child: SizedBox.square(
          dimension: side * .8,
          child: CustomPaint(
            painter: MemoryShapePainter(binding.shape, ink),
            // On the middle of the circle inside a triangle.
            child: Align(
              alignment: binding.shape == DualMemoryShape.triangle
                  ? const Alignment(0, .46)
                  : const Alignment(0, .04),
              child: SizedBox.square(
                dimension: side * .3,
                child: FigureText('${binding.badge}', ink, size: side * .27),
              ),
            ),
          ),
        ),
      );
    },
  );
}

/// What belongs to a letter.
class _Bound extends StatelessWidget {
  const _Bound(this.tag, this.binding, this.ink);

  final String tag;
  final DualMemoryBinding binding;
  final Color ink;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(6),
    child: Column(
      children: [
        Expanded(flex: 2, child: FigureText(tag, ink, size: 40)),
        Expanded(flex: 5, child: _Pair(binding, ink)),
      ],
    ),
  );
}

/// The outline of a [DualMemoryShape].
class MemoryShapePainter extends CustomPainter {
  const MemoryShapePainter(this.shape, this.ink);

  final DualMemoryShape shape;
  final Color ink;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final r = size.shortestSide / 2;
    Path round(
      int corners,
      double turn, {
      double inner = 1,
      double drop = 0,
      double grow = 1,
    }) => Path()
      ..addPolygon([
        for (var i = 0; i < corners; i++)
          center +
              Offset(0, r * drop) +
              Offset.fromDirection(
                turn + i * 2 * math.pi / corners,
                r * grow * (i.isOdd ? inner : 1),
              ),
      ], true);
    final path = switch (shape) {
      DualMemoryShape.circle =>
        Path()..addOval(Rect.fromCircle(center: center, radius: r * .86)),
      DualMemoryShape.square =>
        Path()..addRect(Rect.fromCircle(center: center, radius: r * .78)),
      DualMemoryShape.triangle => round(3, -math.pi / 2, drop: .25, grow: 1.12),
      DualMemoryShape.diamond => round(4, -math.pi / 2),
      DualMemoryShape.star => round(10, -math.pi / 2, inner: .6),
      DualMemoryShape.hexagon => round(6, 0),
    };
    canvas.drawPath(
      path,
      Paint()
        ..color = ink
        ..style = PaintingStyle.stroke
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth = r * .13,
    );
  }

  @override
  bool shouldRepaint(MemoryShapePainter old) =>
      old.shape != shape || old.ink != ink;
}

String _tag(int index) => String.fromCharCode(65 + index);

String _label(AppLocalizations copy, DualMemoryBinding binding) {
  final shape = switch (binding.shape) {
    DualMemoryShape.circle => copy.dualMemoryCircle,
    DualMemoryShape.square => copy.dualMemorySquare,
    DualMemoryShape.triangle => copy.dualMemoryTriangle,
    DualMemoryShape.diamond => copy.dualMemoryDiamond,
    DualMemoryShape.star => copy.dualMemoryStar,
    DualMemoryShape.hexagon => copy.dualMemoryHexagon,
  };
  return copy.dualMemoryPair(shape, binding.badge);
}
