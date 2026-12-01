import 'dart:io';

import 'package:cognivia/games/spatial/mental_rotation_rules.dart';

void main(List<String> args) {
  final seed = args.isEmpty ? null : int.tryParse(args.first);
  final tier = args.length != 2
      ? null
      : RotationTier.values.where((item) => item.name == args[1]).firstOrNull;
  if (seed == null ||
      seed < 1 ||
      seed > RotationPuzzle.maxSeed ||
      tier == null) {
    stderr.writeln(
      'Usage: dart run tools/validation/replay_mental_rotation.dart <seed> <starter|standard|advanced>',
    );
    exitCode = 64;
    return;
  }
  final run = RotationRun(seed: seed, tier: tier);
  stdout.writeln(
    '${RotationPuzzle.gameId} generator ${RotationPuzzle.generatorVersion}, scoring ${RotationRun.scoreVersion}, seed $seed, ${tier.name}',
  );
  while (!run.complete) {
    final puzzle = run.puzzle;
    stdout.writeln('${run.answered + 1}. ${puzzle.reference.cells}');
    for (final (index, option) in puzzle.options.indexed) {
      stdout.writeln('   ${String.fromCharCode(65 + index)} ${option.cells}');
    }
    stdout.writeln(
      '   Match ${String.fromCharCode(65 + puzzle.answerIndex)}, ${puzzle.turns * 90} degrees clockwise',
    );
    run.submit(puzzle.answerIndex);
  }
  stdout.writeln('Score for exact answers: ${run.points}/100');
}
