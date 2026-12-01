import 'dart:convert';
import 'dart:io';

import 'package:cognivia/games/logic/logic_grid_rules.dart';

void main(List<String> args) {
  final seed = args.isEmpty ? null : int.tryParse(args.first);
  final tier = args.length == 2
      ? LogicTier.values.where((tier) => tier.name == args[1]).firstOrNull
      : null;
  if (seed == null || seed < 1 || seed > LogicPuzzle.maxSeed || tier == null) {
    stderr.writeln(
      'Usage: dart run tools/validation/replay_logic_grid.dart <seed 1–${LogicPuzzle.maxSeed}> <starter|standard|advanced>',
    );
    exitCode = 64;
    return;
  }

  final puzzle = LogicPuzzle.generate(seed: seed, tier: tier);
  Object item(LogicItem item) => {
    'group': item.group.name,
    'index': item.index,
  };
  stdout.writeln(
    const JsonEncoder.withIndent('  ').convert({
      'game': LogicPuzzle.gameId,
      'generatorVersion': LogicPuzzle.generatorVersion,
      'scoreVersion': LogicPuzzle.scoreVersion,
      'seed': seed,
      'tier': tier.name,
      'clues': [
        for (final clue in puzzle.clues)
          {
            'left': item(clue.left),
            'kind': clue.kind.name,
            'right': item(clue.right),
          },
      ],
      'solutionCount': LogicGridSolver.solve(
        count: tier.count,
        clues: puzzle.clues,
      ).length,
      'houses': puzzle.solution.houses,
      'pets': puzzle.solution.pets,
    }),
  );
}
