import 'package:flutter/material.dart';

import '../framework/candy_mark.dart';
import '../../core/design/motion.dart';
import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import 'logic_gates_rules.dart';
import 'logic_gates_session.dart';

class LogicGatesScreen extends StatelessWidget {
  const LogicGatesScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final LogicGatesStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      LogicGatesRun,
      LogicGatesSession,
      LogicGatesConflict
    >(
      initialSeed: initialSeed,
      title: copy.logicGatesTitle,
      introduction: copy.logicGatesIntro,
      resultTitle: copy.logicGatesResult,
      resultSummary: (copy, run) => copy.logicGatesMatches(
        run.totalMatches,
        run.roundCount * run.puzzle.rowCount,
      ),
      tierDescription: (index) {
        final tier = LogicGatesTier.values[index];
        return copy.logicGatesScope(tier.rounds, tier.inputs, tier.budget);
      },
      practice: () => LogicGatesRun(const LogicGatesDeck.practice()),
      buildBoard: _board,
      actions: (
        active: store.activeLogicGates,
        latest: store.latestLogicGates,
        start: (seed, tier) => store.startLogicGates(
          seed: seed,
          tier: LogicGatesTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveLogicGates(session, action, activeMs: elapsed),
        saveTime: store.saveLogicGatesTime,
        discard: store.discardLogicGates,
      ),
    );
  }
}

List<Widget> _board(
  BuildContext context,
  LogicGatesRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final theme = Theme.of(context);
  final tier = run.puzzle.tier;
  final gates = run.gates;
  final pending = run.pendingGate;
  final first = run.first;
  final output = run.output;
  final progress = run.reviewing
      ? copy.logicGatesMatches(run.rowMatches, run.puzzle.rowCount)
      : null;
  VoidCallback? whenAllowed(String action) =>
      act == null || !run.canApply(action) ? null : () => act(action);

  return [
    ChoiceHeading(copy.logicGatesTruthTable),
    if (progress != null) ...[const SizedBox(height: 6), Text(progress)],
    const SizedBox(height: 8),
    _TruthTable(run),
    const SizedBox(height: 18),
    ChoiceHeading(copy.logicGatesCircuit),
    const SizedBox(height: 5),
    Text(copy.logicGatesBudget(gates.length, tier.budget)),
    for (final (index, gate) in gates.indexed)
      Padding(
        padding: const EdgeInsets.only(top: 6),
        child: _GateChip(
          index: index,
          label: copy.logicGatesEquation(
            _signal(tier, tier.inputs + index),
            _kind(copy, gate.kind),
            [
              _signal(tier, gate.first),
              if (gate.second case final second?) _signal(tier, second),
            ].join(', '),
          ),
        ),
      ),
    if (output != null)
      Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Text(
          copy.logicGatesOutputFrom(_signal(tier, output)),
          style: theme.textTheme.titleSmall,
        ),
      ),
    if (!run.reviewing) ...[
      const SizedBox(height: 10),
      if (run.selectingSignal) ...[
        Text(switch ((pending, first)) {
          (null, _) => copy.logicGatesPickOutput,
          (final kind?, null) => copy.logicGatesPickFirst(_kind(copy, kind)),
          (final kind?, final signal?) => copy.logicGatesPickSecond(
            _kind(copy, kind),
            _signal(tier, signal),
          ),
        }, style: theme.textTheme.titleSmall),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (var signal = 0; signal < run.signalCount; signal++)
              OutlinedButton(
                onPressed: whenAllowed(LogicGatesRun.signalAction(signal)),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(48, 48),
                ),
                child: Text(_signal(tier, signal)),
              ),
            TextButton(
              onPressed: whenAllowed(LogicGatesRun.cancelAction),
              child: Text(copy.logicGatesCancelWire),
            ),
          ],
        ),
      ] else ...[
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final kind in tier.palette)
              OutlinedButton(
                onPressed: whenAllowed(kind.action),
                child: Text(copy.logicGatesAdd(_kind(copy, kind))),
              ),
          ],
        ),
        Wrap(
          spacing: 8,
          children: [
            OutlinedButton(
              onPressed: whenAllowed(LogicGatesRun.outputAction),
              child: Text(copy.logicGatesChooseOutput),
            ),
            TextButton(
              onPressed: whenAllowed(LogicGatesRun.undoAction),
              child: Text(copy.logicGatesUndo),
            ),
          ],
        ),
        const SizedBox(height: 6),
        FilledButton(
          onPressed: whenAllowed(LogicGatesRun.gradeAction),
          child: Text(copy.logicGatesCheck),
        ),
      ],
    ],
  ];
}

class _TruthTable extends StatelessWidget {
  const _TruthTable(this.run);

  final LogicGatesRun run;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final puzzle = run.puzzle;
    final inputs = puzzle.tier.inputs;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        border: Border.all(color: colors.outlineVariant),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          _line(
            [
              for (var input = 0; input < inputs; input++)
                _signal(puzzle.tier, input),
              copy.logicGatesTarget,
              if (run.reviewing) copy.logicGatesActual,
            ],
            theme.textTheme.labelLarge,
            trailingIcon: run.reviewing ? const SizedBox.shrink() : null,
          ),
          Divider(height: 1, color: colors.outlineVariant),
          for (var row = 0; row < puzzle.rowCount; row++) ...[
            if (row > 0) Divider(height: 1, color: colors.outlineVariant),
            _row(context, row),
          ],
        ],
      ),
    );
  }

  Widget _row(BuildContext context, int row) {
    final copy = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final puzzle = run.puzzle;
    final bits = [
      for (var signal = 0; signal < puzzle.tier.inputs; signal++)
        _bit(LogicCircuitPuzzle.input(row, signal)),
    ];
    final target = _bit(puzzle.target(row));
    final actual = run.reviewing ? _bit(run.outputAt(row)!) : null;
    final matches = target == actual;
    final assignment = bits.indexed
        .map((item) => '${_signal(puzzle.tier, item.$1)} ${item.$2}')
        .join(', ');
    return Semantics(
      container: true,
      excludeSemantics: true,
      label: actual == null
          ? copy.logicGatesTargetRow(assignment, target)
          : copy.logicGatesGradedRow(
              assignment,
              target,
              actual,
              matches ? copy.logicGatesMatched : copy.logicGatesMissed,
            ),
      child: ColoredBox(
        color: actual != null && !matches
            ? colors.errorContainer
            : Colors.transparent,
        child: _line(
          [...bits, target, ?actual],
          actual == null || matches
              ? theme.textTheme.bodyMedium
              : theme.textTheme.bodyMedium?.copyWith(
                  color: colors.onErrorContainer,
                ),
          trailingIcon: actual == null
              ? null
              : Icon(
                  matches ? CandyIcons.check : CandyIcons.cross,
                  size: 16,
                  color: matches ? colors.primary : colors.onErrorContainer,
                ),
        ),
      ),
    );
  }

  Widget _line(List<String> cells, TextStyle? style, {Widget? trailingIcon}) =>
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 5),
        child: Row(
          children: [
            for (final cell in cells)
              Expanded(
                child: Text(cell, style: style, textAlign: TextAlign.center),
              ),
            if (trailingIcon != null) SizedBox(width: 22, child: trailingIcon),
          ],
        ),
      );
}

String _bit(bool value) => value ? '1' : '0';

String _signal(LogicGatesTier tier, int signal) => signal < tier.inputs
    ? String.fromCharCode(65 + signal)
    : 'G${signal - tier.inputs + 1}';

String _kind(AppLocalizations copy, LogicGateKind kind) => switch (kind) {
  LogicGateKind.not => copy.booleanChallengeNot,
  LogicGateKind.and => copy.booleanChallengeAnd,
  LogicGateKind.or => copy.booleanChallengeOr,
  LogicGateKind.xor => copy.booleanChallengeXor,
};

/// A gate as a circuit-board chip: a lit LED, the equation in light text
/// and a pulse of current that runs once along the trace beneath it.
class _GateChip extends StatelessWidget {
  const _GateChip({required this.index, required this.label});

  final int index;
  final String label;

  @override
  Widget build(BuildContext context) {
    final still = Motion.still(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        gradient: const LinearGradient(
          colors: [Color(0xff0f3d2e), Color(0xff14532d)],
        ),
        border: Border.all(color: const Color(0xff22c55e), width: 1),
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Row(
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: Color(0xff4ade80),
                  boxShadow: [
                    BoxShadow(color: Color(0xaa4ade80), blurRadius: 8),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    color: Color(0xffdcfce7),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: -8,
            height: 6,
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: still ? 1 : 0, end: 1),
              duration: Duration(milliseconds: 650 + 120 * index),
              builder: (context, t, _) => CustomPaint(
                painter: _Trace(
                  ((t * (650 + 120 * index) - 120 * index) / 650).clamp(0, 1),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Trace extends CustomPainter {
  const _Trace(this.t);

  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final y = size.height / 2;
    canvas.drawLine(
      Offset(0, y),
      Offset(size.width, y),
      Paint()
        ..color = const Color(0x6622c55e)
        ..strokeWidth = 2,
    );
    if (t <= 0 || t >= 1) return;
    final x = size.width * t;
    canvas.drawCircle(
      Offset(x, y),
      6,
      Paint()
        ..color = const Color(0x8886efac)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );
    canvas.drawCircle(Offset(x, y), 2.5, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(_Trace old) => old.t != t;
}
