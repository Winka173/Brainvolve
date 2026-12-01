import 'dart:io';

import 'package:cognivia/games/multitasking/dual_task_rules.dart';

void main(List<String> args) {
  final seed = int.tryParse(args.firstOrNull ?? '');
  final tier = DualTier.values
      .where((tier) => args.length == 2 && tier.name == args.last)
      .firstOrNull;
  if (seed == null || seed < 1 || seed > DualRun.maxSeed || tier == null) {
    throw ArgumentError(
      'Usage: replay_dual_task.dart SEED starter|standard|advanced',
    );
  }
  final run = DualRun(seed: seed, tier: tier, timed: true);
  while (!run.complete) {
    final cue = run.cue;
    final round = run.answered + 1;
    final lead = cue.lead.name;
    final delay = cue.leadMs;
    final target = cue.target + 1;
    final signal = cue.signal + 1;
    final number = cue.number;
    stdout.writeln(
      'Pair $round: $lead first, stagger $delay ms; target $target, signal $signal, number $number',
    );
    run.record((
      spatial: DualAttempt(cue.target == cue.signal ? 1 : 0),
      number: DualAttempt(cue.number.isOdd ? 1 : 0),
    ));
  }
  final score = run.points;
  stdout.writeln('Perfect replay score: $score');
}
