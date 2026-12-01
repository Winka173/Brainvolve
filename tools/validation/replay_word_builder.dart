import 'dart:io';

import 'package:cognivia/games/language/word_builder_rules.dart';

void main(List<String> args) {
  final seed = args.isEmpty ? null : int.tryParse(args[0]);
  final language = args.length == 3
      ? WordLanguage.values.where((item) => item.name == args[1]).firstOrNull
      : null;
  final tier = args.length == 3
      ? WordTier.values.where((item) => item.name == args[2]).firstOrNull
      : null;
  if (seed == null ||
      seed < 1 ||
      seed > WordBoard.maxSeed ||
      language == null ||
      tier == null) {
    stderr.writeln(
      'Usage: dart run tools/validation/replay_word_builder.dart <seed> <english|vietnamese> <starter|standard|advanced>',
    );
    exitCode = 64;
    return;
  }
  final run = WordRun(seed: seed, tier: tier, language: language);
  stdout.writeln(
    '${WordBoard.gameId} generator ${WordBoard.generatorVersion}, lexicon ${WordBoard.lexiconVersion}, scoring ${WordRun.scoreVersion}',
  );
  while (!run.complete) {
    final board = run.round.board;
    stdout.writeln(
      '${run.answered + 1}. ${board.tiles.join(' ')} → ${board.solutions.join(', ')}',
    );
    run.advance();
  }
}
