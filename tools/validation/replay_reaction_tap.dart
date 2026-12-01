import 'dart:io';

import 'package:cognivia/games/speed/reaction_tap_rules.dart';

void main(List<String> args) {
  final seed = args.isEmpty ? null : int.tryParse(args.first);
  final tier = args.length != 2
      ? null
      : ReactionTier.values.where((tier) => tier.name == args[1]).firstOrNull;
  if (seed == null || seed < 1 || seed > ReactionPlan.maxSeed || tier == null) {
    stderr.writeln(
      'Usage: dart run tools/validation/replay_reaction_tap.dart <seed> <starter|standard|advanced>',
    );
    exitCode = 64;
    return;
  }
  final plan = ReactionPlan(seed: seed, tier: tier);
  stdout.writeln(
    '${ReactionPlan.gameId} generator ${ReactionPlan.generatorVersion}, scoring ${ReactionRun.scoreVersion}, seed $seed, ${tier.name}',
  );
  for (var index = 0; index < tier.rounds; index++) {
    stdout.writeln(
      '${index + 1}. Wait ${plan.delay(index, attempt: 0).inMilliseconds} ms. Response budget ${tier.windowMs} ms.',
    );
  }
}
