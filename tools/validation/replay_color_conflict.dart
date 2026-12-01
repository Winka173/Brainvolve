import 'dart:io';

import 'package:cognivia/games/attention/color_conflict_rules.dart';

void main(List<String> args) {
  final seed = args.isEmpty ? null : int.tryParse(args.first);
  final tier = args.length != 2
      ? null
      : ColorConflictTier.values
            .where((item) => item.name == args[1])
            .firstOrNull;
  if (seed == null ||
      seed < 1 ||
      seed > ColorConflictDeck.maxSeed ||
      tier == null) {
    stderr.writeln(
      'Usage: dart run tools/validation/replay_color_conflict.dart <seed> <starter|standard|advanced>',
    );
    exitCode = 64;
    return;
  }

  final deck = ColorConflictDeck.generate(seed: seed, tier: tier);
  final run = ColorConflictRun(deck, timed: false);
  stdout.writeln(
    '${ColorConflictDeck.gameId} generator ${ColorConflictDeck.generatorVersion}, scoring ${ColorConflictRun.scoreVersion}, seed $seed, ${tier.name}',
  );
  for (final (index, prompt) in deck.prompts.indexed) {
    stdout.writeln(
      '${index + 1}. ${prompt.rule.name}: word=${prompt.word.name}, ink=${prompt.ink.name}, answer=${prompt.correct.name}',
    );
    run.submit(prompt.correct);
  }
  stdout.writeln('Score for exact answers: ${run.points}/100');
}
