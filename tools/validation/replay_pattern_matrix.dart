import 'dart:io';

import 'package:cognivia/games/patterns/pattern_matrix_rules.dart';

void main(List<String> args) {
  final seed = int.tryParse(args.firstOrNull ?? '');
  final tier = PatternTier.values
      .where((tier) => args.length == 2 && tier.name == args.last)
      .firstOrNull;
  if (seed == null ||
      seed < 1 ||
      seed > PatternPuzzle.maxSeed ||
      tier == null) {
    throw ArgumentError(
      'Usage: replay_pattern_matrix.dart SEED starter|standard|advanced',
    );
  }
  final run = PatternRun(seed: seed, tier: tier);
  while (!run.complete) {
    final puzzle = run.puzzle;
    final roundNumber = run.answered + 1;
    stdout.writeln('Matrix $roundNumber');
    for (var row = 0; row < 3; row++) {
      final clues = puzzle.clues.skip(row * 3).take(3).join(' ');
      stdout.writeln(row == 2 ? '$clues ???' : clues);
    }
    final options = puzzle.options.join(' ');
    stdout.writeln('Options: $options');
    final answer = String.fromCharCode(65 + puzzle.answerIndex);
    stdout.writeln('Answer: $answer');
    run.submit(puzzle.answerIndex);
  }
  final score = run.points;
  stdout.writeln('Score: $score');
}
