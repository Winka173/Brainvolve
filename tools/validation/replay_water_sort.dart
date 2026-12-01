import 'dart:io';

import 'package:cognivia/games/problem_solving/water_sort_rules.dart';

void main(List<String> args) {
  final seed = args.isEmpty ? null : int.tryParse(args.first);
  final tier = args.length == 2
      ? WaterTier.values.where((item) => item.name == args[1]).firstOrNull
      : null;
  if (seed == null || seed < 1 || seed > WaterPuzzle.maxSeed || tier == null) {
    stderr.writeln(
      'Usage: dart run tools/validation/replay_water_sort.dart <seed> <starter|standard|advanced>',
    );
    exitCode = 64;
    return;
  }
  final puzzle = WaterPuzzle.generate(seed: seed, tier: tier);
  final run = WaterRun(puzzle);
  stdout.writeln(
    '${WaterPuzzle.gameId} generator ${WaterPuzzle.generatorVersion}, scoring ${WaterRun.scoreVersion}, seed $seed, ${tier.name}',
  );
  stdout.writeln('Bottom-to-top tubes: ${puzzle.start.tubes}');
  for (final move in puzzle.solution) {
    if (!run.pour(move)) {
      throw StateError('The stored solution contains an illegal pour.');
    }
    stdout.writeln('${move.from + 1} → ${move.to + 1}: ${run.board.tubes}');
  }
  if (!run.board.solved) {
    throw StateError('The stored solution did not solve the puzzle.');
  }
  stdout.writeln('Score for the reference solution: ${run.points}/100');
}
