import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/buffered_round_input.dart';
import '../framework/choice_training_screen.dart';
import '../framework/play/play.dart';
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
      playRound: _play,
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

PlayRound _play(
  BuildContext context,
  LogicGatesRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final tier = run.puzzle.tier;
  final placed = PlayAsk(
    copy.logicGatesBudget(run.gates.length, tier.budget),
    note: switch (run.output) {
      // The first boards have room to say what to do.
      null when run.gates.isEmpty && run.puzzle.rowCount == 4 =>
        copy.logicGatesIntro,
      null => null,
      final output => copy.logicGatesOutputFrom(_signal(tier, output)),
    },
    brief: true,
  );
  PlayAsk brief(String text) => PlayAsk(text, brief: true);
  final ask = switch ((run.pendingGate, run.first)) {
    _ when run.reviewing => brief(
      copy.logicGatesMatches(run.rowMatches, run.puzzle.rowCount),
    ),
    (null, _) when run.selectingOutput => brief(copy.logicGatesPickOutput),
    (null, _) => placed,
    (final kind?, null) => brief(copy.logicGatesPickFirst(_kind(copy, kind))),
    (final kind?, final signal?) => brief(
      copy.logicGatesPickSecond(_kind(copy, kind), _signal(tier, signal)),
    ),
  };
  return PlayRound(
    ask: ask,
    asks: [
      placed,
      if (run.puzzle.rowCount == 4)
        PlayAsk(placed.title, note: copy.logicGatesIntro, brief: true),
      brief(copy.logicGatesPickOutput),
      for (final kind in tier.palette)
        brief(
          kind.arity == 1
              ? copy.logicGatesPickFirst(_kind(copy, kind))
              : copy.logicGatesPickSecond(_kind(copy, kind), 'G2'),
        ),
    ],
    said: run.reviewing ? saidVerdict(context, run.correct, ask.title) : null,
    minBoard: 176 + math.max(run.puzzle.rowCount * 24 + 40, 190),
    hold: 1500,
    board: BufferedRoundInput(
      key: ValueKey(run.round),
      run: run,
      send: act,
      builder: (context, queue) =>
          _Bench(run: run, send: act == null ? null : queue),
    ),
    action: FilledButton(
      onPressed: act != null && run.canApply(LogicGatesRun.gradeAction)
          ? () => act(LogicGatesRun.gradeAction)
          : null,
      child: Text(copy.logicGatesCheck, textAlign: TextAlign.center),
    ),
  );
}

/// The table to match, the circuit so far and the keys that build it.
class _Bench extends StatelessWidget {
  const _Bench({required this.run, required this.send});

  final LogicGatesRun run;
  final ValueChanged<String>? send;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final tier = run.puzzle.tier;
    VoidCallback? click(String action) =>
        send == null || !run.canApply(action) ? null : () => send!(action);
    final picking = run.selectingSignal;
    // Every row is as wide as the board, whatever it holds.
    final keys = Column(
      spacing: 8,
      children: [
        for (final row in <List<PadKey>>[
          [
            for (final kind in tier.palette)
              PadKey(
                text: _kind(copy, kind),
                label: copy.logicGatesAdd(_kind(copy, kind)),
                look: run.pendingGate == kind ? PieceLook.lit : PieceLook.idle,
                onTap: click(kind.action),
              ),
          ],
          [
            for (var s = 0; s < tier.inputs + tier.budget; s++)
              PadKey(
                text: _signal(tier, s),
                face: PlayTone.letter(s < tier.inputs ? 1 : 4),
                look: run.first == s ? PieceLook.lit : PieceLook.idle,
                onTap: picking && s < run.signalCount
                    ? click(LogicGatesRun.signalAction(s))
                    : null,
              ),
          ],
          [
            PadKey(
              text: copy.logicGatesChooseOutput,
              flex: 2,
              face: PlayTone.plain,
              look: run.selectingOutput ? PieceLook.lit : PieceLook.idle,
              onTap: click(LogicGatesRun.outputAction),
            ),
            picking
                ? PadKey(
                    icon: Icons.close_rounded,
                    label: copy.logicGatesCancelWire,
                    face: PlayTone.plain,
                    onTap: click(LogicGatesRun.cancelAction),
                  )
                : PadKey(
                    icon: Icons.undo_rounded,
                    label: copy.logicGatesUndo,
                    face: PlayTone.plain,
                    onTap: click(LogicGatesRun.undoAction),
                  ),
          ],
        ])
          Expanded(child: PlayPad(size: 21, rows: [row])),
      ],
    );
    final facts = Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        Expanded(flex: run.puzzle.tier.inputs + 4, child: _TruthTable(run)),
        Expanded(flex: 7, child: _Circuit(run)),
      ],
    );
    return LayoutBuilder(
      builder: (context, box) => PlayFrame.sideways(context)
          ? Row(
              spacing: 12,
              children: [
                Expanded(flex: 6, child: facts),
                Expanded(flex: 5, child: keys),
              ],
            )
          : Column(
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: 14,
              children: [
                Flexible(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxHeight: math.max(run.puzzle.rowCount * 44.0 + 60, 250),
                    ),
                    child: facts,
                  ),
                ),
                SizedBox(height: 176, child: keys),
              ],
            ),
    );
  }
}

/// Every combination of the inputs with the output that is wanted and, once
/// checked, the one the circuit gives.
class _TruthTable extends StatelessWidget {
  const _TruthTable(this.run);

  final LogicGatesRun run;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final tone = PlayTheme.of(context);
    final puzzle = run.puzzle;
    final inputs = puzzle.tier.inputs;
    Widget line(List<Widget> cells) => Expanded(
      child: Row(
        textDirection: TextDirection.ltr,
        spacing: 3,
        children: [
          for (final (i, cell) in cells.indexed)
            Expanded(flex: i < inputs ? 2 : 3, child: cell),
        ],
      ),
    );
    return PlayWell(
      radius: 16,
      child: Padding(
        padding: const EdgeInsets.all(7),
        child: Column(
          spacing: 3,
          children: [
            ExcludeSemantics(
              child: SizedBox(
                height: 26,
                child: Column(
                  children: [
                    line([
                      for (var i = 0; i < inputs; i++)
                        CellText(_signal(puzzle.tier, i), tone.ink, size: .8),
                      Icon(Icons.flag_rounded, color: tone.ink, size: 21),
                      if (run.reviewing)
                        Icon(Icons.bolt_rounded, color: tone.ink, size: 21),
                    ]),
                  ],
                ),
              ),
            ),
            for (var row = 0; row < puzzle.rowCount; row++)
              () {
                final bits = [
                  for (var i = 0; i < inputs; i++)
                    LogicCircuitPuzzle.input(row, i),
                ];
                final target = puzzle.target(row);
                final actual = run.reviewing ? run.outputAt(row) : null;
                final given = bits.indexed
                    .map(
                      (bit) =>
                          '${_signal(puzzle.tier, bit.$1)} ${_bit(bit.$2)}',
                    )
                    .join(', ');
                return Expanded(
                  child: Semantics(
                    container: true,
                    excludeSemantics: true,
                    label: actual == null
                        ? copy.logicGatesTargetRow(given, _bit(target))
                        : copy.logicGatesGradedRow(
                            given,
                            _bit(target),
                            _bit(actual),
                            target == actual
                                ? copy.logicGatesMatched
                                : copy.logicGatesMissed,
                          ),
                    child: Column(
                      children: [
                        line([
                          for (final bit in bits)
                            CellText(_bit(bit), tone.ink, size: .72),
                          _Lamp(target),
                          if (actual != null)
                            _Lamp(actual, right: target == actual),
                        ]),
                      ],
                    ),
                  ),
                );
              }(),
          ],
        ),
      ),
    );
  }
}

/// A 1 is a full lamp and a 0 an empty one.
class _Lamp extends StatelessWidget {
  const _Lamp(this.on, {this.right});

  final bool on;
  final bool? right;

  @override
  Widget build(BuildContext context) {
    final tone = PlayTheme.of(context);
    final fill = right == null
        ? (on ? tone.ink : tone.ground)
        : right!
        ? PlayTone.right
        : PlayTone.wrong;
    final ink = right != null
        ? PlayTone.onVerdict
        : on
        ? tone.ground
        : tone.ink;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: fill,
        border: Border.all(
          color: right == null ? tone.ink : PlayTone.onVerdict,
          width: 2,
        ),
        borderRadius: BorderRadius.circular(9),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (right case final right?)
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: 3,
              children: [
                Flexible(child: CellText(_bit(on), ink, size: .72)),
                VerdictMark(right, 1, ink, 11),
              ],
            )
          else
            CellText(_bit(on), ink, size: .72),
        ],
      ),
    );
  }
}

/// The gates in the order they were placed, each a sentence of signals, with
/// free places for those still to come.
class _Circuit extends StatelessWidget {
  const _Circuit(this.run);

  final LogicGatesRun run;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final tone = PlayTheme.of(context);
    final tier = run.puzzle.tier;
    final gates = run.gates;
    String words(LogicGateKind kind, int? first, int? second) {
      final a = first == null ? '?' : _signal(tier, first);
      final b = second == null ? '?' : _signal(tier, second);
      return kind.arity == 1
          ? '${_kind(copy, kind)} $a'
          : '$a ${_kind(copy, kind)} $b';
    }

    return Column(
      spacing: 6,
      children: [
        for (var i = 0; i < tier.budget; i++)
          Expanded(
            child: () {
              final signal = tier.inputs + i;
              final gate = i < gates.length ? gates[i] : null;
              final pending = i == gates.length ? run.pendingGate : null;
              if (gate == null && pending == null) {
                return PlayWell(
                  radius: 14,
                  child: CellText(
                    _signal(tier, signal),
                    tone.ink.withValues(alpha: .55),
                    size: .36,
                  ),
                );
              }
              final output = run.output == signal;
              return Semantics(
                container: true,
                excludeSemantics: true,
                label: gate == null
                    ? words(pending!, run.first, null)
                    : [
                        copy.logicGatesEquation(
                          _signal(tier, signal),
                          _kind(copy, gate.kind),
                          [
                            _signal(tier, gate.first),
                            if (gate.second case final second?)
                              _signal(tier, second),
                          ].join(', '),
                        ),
                        if (output)
                          copy.logicGatesOutputFrom(_signal(tier, signal)),
                      ].join('. '),
                child: CellPiece(
                  radius: 14,
                  child: Row(
                    children: [
                      SizedBox(
                        width: 40,
                        child: Padding(
                          padding: const EdgeInsets.all(5),
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: PlayTone.letter(4),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Center(
                              child: FigureText(
                                _signal(tier, signal),
                                PlayTone.onFace,
                                size: 19,
                              ),
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: PieceText(
                          gate == null
                              ? words(pending!, run.first, null)
                              : words(gate.kind, gate.first, gate.second),
                          color: PlayTone.onFace,
                          size: 21,
                          pad: const EdgeInsets.symmetric(horizontal: 4),
                        ),
                      ),
                      if (output)
                        const Padding(
                          padding: EdgeInsetsDirectional.only(end: 6),
                          child: Icon(
                            Icons.bolt_rounded,
                            color: PlayTone.onFace,
                            size: 24,
                          ),
                        ),
                    ],
                  ),
                ),
              );
            }(),
          ),
      ],
    );
  }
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
