import 'dart:io';

import 'package:cognivia/games/math/quick_addition_rules.dart';

void main(List<String> args) {
  final seed = args.isEmpty ? null : int.tryParse(args.first);
  final tier = args.length != 2
      ? null
      : AdditionTier.values.where((item) => item.name == args[1]).firstOrNull;
  if (seed == null || seed < 1 || seed > AdditionDeck.maxSeed || tier == null) {
    stderr.writeln(
      'Usage: dart run tools/validation/replay_quick_addition.dart <seed> <starter|standard|advanced>',
    );
    exitCode = 64;
    return;
  }
  final deck = AdditionDeck.generate(seed: seed, tier: tier);
  final run = AdditionRun(deck);
  stdout.writeln(
    '${AdditionDeck.gameId} generator ${AdditionDeck.generatorVersion}, scoring ${AdditionRun.scoreVersion}, seed $seed, ${tier.name}',
  );
  for (final (index, question) in deck.questions.indexed) {
    stdout.writeln(
      '${index + 1}. ${question.first} + ${question.second} = ${question.answer} (${question.carries} carries)',
    );
    run.answer(question.answer.toString());
  }
  stdout.writeln('Score for exact answers: ${run.points}/100');
}
