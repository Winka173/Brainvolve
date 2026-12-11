import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/buffered_round_input.dart';
import '../framework/choice_training_screen.dart';
import 'circuit_puzzle_rules.dart';
import 'circuit_puzzle_session.dart';

class CircuitPuzzleScreen extends StatelessWidget {
  const CircuitPuzzleScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final CircuitPuzzleStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      CircuitPuzzleRun,
      CircuitPuzzleSession,
      CircuitPuzzleConflict
    >(
      initialSeed: initialSeed,
      title: copy.circuitPuzzleTitle,
      introduction: copy.circuitPuzzleIntro,
      resultTitle: copy.circuitPuzzleResult,
      resultSummary: (copy, run) =>
          copy.circuitPuzzleSummary(run.totalCorrect, run.roundCount),
      tierDescription: (index) {
        final tier = CircuitPuzzleTier.values[index];
        return copy.circuitPuzzleScope(
          tier.rounds,
          tier.switches,
          tier.gates,
          tier.lamps,
        );
      },
      practice: () => CircuitPuzzleRun(CircuitPuzzleDeck.practice()),
      buildBoard: (context, run, act) => [
        BufferedRoundInput(
          key: ValueKey(run.round),
          run: run,
          send: act,
          builder: (context, submit) => _CircuitBoard(run, submit),
        ),
      ],
      actions: (
        active: store.activeCircuitPuzzle,
        latest: store.latestCircuitPuzzle,
        start: (seed, tier) => store.startCircuitPuzzle(
          seed: seed,
          tier: CircuitPuzzleTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveCircuitPuzzle(session, action, activeMs: elapsed),
        saveTime: store.saveCircuitPuzzleTime,
        discard: store.discardCircuitPuzzle,
      ),
    );
  }
}

String switchName(int index) => String.fromCharCode(65 + index);
String gateName(int index) => 'G${index + 1}';
String wireName(Wire wire) =>
    wire.gate ? gateName(wire.index) : switchName(wire.index);

String gateText(AppLocalizations copy, Gate gate) => switch (gate.kind) {
  GateKind.not => copy.circuitPuzzleNot(wireName(gate.inputs.first)),
  GateKind.and => copy.circuitPuzzleAnd(
    wireName(gate.inputs[0]),
    wireName(gate.inputs[1]),
  ),
  GateKind.or => copy.circuitPuzzleOr(
    wireName(gate.inputs[0]),
    wireName(gate.inputs[1]),
  ),
  GateKind.xor => copy.circuitPuzzleXor(
    wireName(gate.inputs[0]),
    wireName(gate.inputs[1]),
  ),
};

class _CircuitBoard extends StatelessWidget {
  const _CircuitBoard(this.run, this.submit);

  final CircuitPuzzleRun run;
  final ValueChanged<String> submit;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final circuit = run.circuit;
    final lit = run.lit;
    VoidCallback? perform(String action) =>
        run.canApply(action) ? () => submit(action) : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ChoiceHeading(
          !run.reviewing
              ? copy.circuitPuzzlePrompt
              : run.correct
              ? copy.circuitPuzzleCorrect
              : copy.circuitPuzzleIncorrect,
        ),
        const SizedBox(height: 8),
        Text(
          copy.circuitPuzzleGatesTitle,
          style: Theme.of(context).textTheme.titleSmall,
        ),
        for (final (g, gate) in circuit.gates.indexed)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Text(
              copy.circuitPuzzleGate(gateName(g), gateText(copy, gate)),
            ),
          ),
        const SizedBox(height: 8),
        Text(
          copy.circuitPuzzleLampsTitle,
          style: Theme.of(context).textTheme.titleSmall,
        ),
        for (final (l, lamp) in circuit.lamps.indexed)
          Semantics(
            container: true,
            label: copy.circuitPuzzleLamp(
              l + 1,
              wireName(lamp),
              circuit.targets[l] ? copy.circuitPuzzleOn : copy.circuitPuzzleOff,
              lit[l] ? copy.circuitPuzzleOn : copy.circuitPuzzleOff,
            ),
            excludeSemantics: true,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Row(
                children: [
                  Icon(
                    lit[l] ? Icons.lightbulb : Icons.lightbulb_outline,
                    color: lit[l] ? colors.tertiary : colors.outline,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      copy.circuitPuzzleLamp(
                        l + 1,
                        wireName(lamp),
                        circuit.targets[l]
                            ? copy.circuitPuzzleOn
                            : copy.circuitPuzzleOff,
                        lit[l] ? copy.circuitPuzzleOn : copy.circuitPuzzleOff,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        const SizedBox(height: 10),
        if (!run.reviewing) ...[
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (var s = 0; s < circuit.switches; s++)
                FilterChip(
                  selected: run.on[s],
                  onSelected: (_) =>
                      perform(CircuitPuzzleRun.switchAction(s))?.call(),
                  label: Text(
                    copy.circuitPuzzleSwitch(
                      switchName(s),
                      run.on[s] ? copy.circuitPuzzleOn : copy.circuitPuzzleOff,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(copy.circuitPuzzleHelp),
          if (run.exhausted) Text(copy.spatialGridLimit),
          const SizedBox(height: 6),
          FilledButton(
            onPressed: perform(CircuitPuzzleRun.checkAction),
            child: Text(copy.circuitPuzzleCheck),
          ),
        ],
      ],
    );
  }
}
