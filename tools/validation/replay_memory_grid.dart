import 'dart:convert';
import 'dart:io';

import 'package:cognivia/games/memory/memory_grid_rules.dart';

void main(List<String> args) {
  final seed = args.isEmpty ? null : int.tryParse(args.first);
  final tier = args.length == 2
      ? MemoryTier.values.where((tier) => tier.name == args[1]).firstOrNull
      : null;
  if (seed == null || seed < 1 || seed > MemoryBoard.maxSeed || tier == null) {
    stderr.writeln(
      'Usage: dart run tools/validation/replay_memory_grid.dart '
      '<seed 1–${MemoryBoard.maxSeed}> <starter|standard|advanced>',
    );
    exitCode = 64;
    return;
  }

  final run = MemoryRun(seed: seed, tier: tier);
  final rounds = <Map<String, Object>>[];
  while (!run.isComplete) {
    final board = run.board;
    final targets = board.targets.toList()..sort();
    rounds.add({
      'round': run.completedRounds + 1,
      'targets': targets,
      'scoreForExactAnswer': run.submit(targets.toSet()).points,
    });
  }
  stdout.writeln(
    const JsonEncoder.withIndent('  ').convert({
      'game': 'MEM01',
      'generatorVersion': MemoryBoard.generatorVersion,
      'scoreVersion': MemoryRoundResult.scoreVersion,
      'seed': seed,
      'tier': tier.name,
      'side': tier.side,
      'rounds': rounds,
      'sessionScoreForExactAnswers': run.score,
    }),
  );
}
