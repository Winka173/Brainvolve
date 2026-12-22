import 'package:cognivia/games/attention/focus_target_rules.dart';
import 'package:cognivia/games/attention/symbol_scanner_rules.dart';
import 'package:cognivia/games/attention/target_counting_rules.dart';
import 'package:cognivia/games/attention/visual_filter_rules.dart';
import 'package:cognivia/games/framework/buffered_round_input.dart';
import 'package:cognivia/games/framework/choice_run.dart';
import 'package:cognivia/games/framework/play/play.dart';
import 'package:cognivia/games/language/anagram_rules.dart';
import 'package:cognivia/games/language/four_groups_rules.dart';
import 'package:cognivia/games/language/letter_hive_rules.dart';
import 'package:cognivia/games/language/mini_crossword_rules.dart';
import 'package:cognivia/games/language/sentence_order_rules.dart';
import 'package:cognivia/games/language/word_builder_rules.dart';
import 'package:cognivia/games/language/word_guess_rules.dart';
import 'package:cognivia/games/logic/code_breaker_rules.dart';
import 'package:cognivia/games/logic/constraint_puzzle_rules.dart';
import 'package:cognivia/games/logic/domino_logic_rules.dart';
import 'package:cognivia/games/logic/grid_puzzle.dart';
import 'package:cognivia/games/logic/knights_tour_rules.dart';
import 'package:cognivia/games/logic/order_puzzle_rules.dart';
import 'package:cognivia/games/math/division_master_rules.dart';
import 'package:cognivia/games/math/equation_builder_rules.dart';
import 'package:cognivia/games/math/financial_math_rules.dart';
import 'package:cognivia/games/math/math_matrix_rules.dart';
import 'package:cognivia/games/math/math_sprint_rules.dart';
import 'package:cognivia/games/math/mental_arithmetic_rules.dart';
import 'package:cognivia/games/math/missing_number_rules.dart';
import 'package:cognivia/games/math/multiplication_rush_rules.dart';
import 'package:cognivia/games/math/number_sorting_rules.dart';
import 'package:cognivia/games/math/percentage_challenge_rules.dart';
import 'package:cognivia/games/math/ratio_puzzle_rules.dart';
import 'package:cognivia/games/math/target_number_rules.dart';
import 'package:cognivia/games/math/prime_hunter_rules.dart';
import 'package:cognivia/games/logic/shape_deduction_rules.dart';
import 'package:cognivia/games/patterns/mosaic_match_rules.dart';
import 'package:cognivia/games/patterns/pattern_sorting_rules.dart';
import 'package:cognivia/games/problem_solving/lights_out_rules.dart';
import 'package:cognivia/games/problem_solving/limited_moves_rules.dart';
import 'package:cognivia/games/spatial/spatial_grid_rules.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../test/support/grid_game_checks.dart' show solveActions;

/// Plays one game far enough to see every state of its board.
class StageDriver {
  StageDriver(
    this.tester,
    this.copy, {
    required this.id,
    required this.shot,
    required this.languageCode,
    this.tier = 0,
    this.timed = true,
  });

  final WidgetTester tester;
  final AppLocalizations copy;
  final String id, languageCode;
  final int tier;
  final bool timed;
  final Future<void> Function(String name) shot;

  Future<void> run(int ms) async {
    for (var t = 0; t < ms; t += 40) {
      await tester.pump(const Duration(milliseconds: 40));
    }
  }

  Future<bool> tap(Finder all, [int after = 300, int at = 0]) async {
    bool gone() => all.evaluate().length <= at;
    if (gone()) return false;
    final target = all.at(at);
    await tester.ensureVisible(target);
    await tester.pump();
    if (gone()) return false;
    await tester.tap(target, warnIfMissed: false);
    await run(after);
    return true;
  }

  PlayFrame? get frame => find
      .byType(PlayFrame)
      .evaluate()
      .map((e) => e.widget as PlayFrame)
      .lastOrNull;

  Future<void> next() async {
    for (final text in {
      copy.next,
      copy.sequenceNextRound,
      copy.timedChoiceNext,
      copy.mathSprintNextBlock,
      copy.viewResults,
    }) {
      if (await tap(find.text(text), 700)) return;
    }
    await run(1900);
  }

  Future<void> start() async {
    await run(1000);
    await shot('intro');
    if (tier > 0) {
      await tap(
        find.widgetWithText(
          ChoiceChip,
          [copy.starter, copy.standard, copy.advanced][tier],
        ),
      );
    }
    if (timed) {
      await tap(find.widgetWithText(ChoiceChip, copy.historyTimed));
    }
    await tap(find.text(copy.start), 700);
  }

  /// Another session from the result, whose buttons may start below the fold.
  Future<void> again() async {
    final button = find.text(copy.resultPlayAgain);
    for (var i = 0; i < 8 && button.evaluate().isEmpty; i++) {
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -300));
      await run(200);
    }
    await tap(button, 900);
    await tap(find.text(copy.start), 900);
  }

  Future<void> play() async {
    await start();
    await switch (id) {
      'LOG21' ||
      'LOG22' ||
      'LOG23' ||
      'LOG24' ||
      'LOG25' ||
      'LOG26' ||
      'LOG27' ||
      'LOG28' => _grid(),
      'LOG17' => _knight(),
      'SPA13' => _spatial(),
      'MAT16' => _primes(),
      'MAT17' => _matrix(),
      'MAT21' => _merge(),
      'PRB15' || 'PRB16' => _lights(),
      'PAT07' => _mosaic(),
      'ATT01' => _marks(copy.check),
      'ATT03' => _search(),
      'ATT06' => _scanner(),
      'ATT08' => _counting(),
      'ATT14' => _marks(copy.visualFilterCheck),
      'LAN17' => _guess(),
      'MAT02' => _subtract(),
      'MAT03' ||
      'MAT04' ||
      'MAT07' ||
      'MAT08' ||
      'MAT10' ||
      'MAT13' ||
      'MAT18' ||
      'MAT20' => _numbers(),
      'LAN10' || 'LAN11' => _words(),
      'LAN22' => _crossword(),
      'LAN02' => _anagram(),
      'LAN06' => _sentence(),
      'MAT06' => _equation(),
      'MAT14' || 'LOG10' => _order(),
      'LAN18' => _groups(),
      'LAN19' => _trim(),
      'LAN21' => _hive(),
      'MAT15' => _target(),
      'MAT24' => _make(),
      'LOG07' => _constraint(),
      'LOG08' => _code(),
      'LOG15' => _design(),
      'LOG18' => _domino(),
      'PAT13' => _sorting(),
      'MEM15' => _recall(),
      _ => _stream(),
    };
  }

  /// Taps answers until a right and a wrong one were seen, then to the end.
  Future<void> _stream() async {
    await shot('ready');
    await tap(find.text(copy.timedChoiceStart), 120);
    await tap(find.text(copy.attentionSwitchShow), 120);
    await shot('play');
    if (frame?.hud.time case final time?) {
      await run((time.total.inMilliseconds * .76 - 240).round());
      await shot('low');
    }
    final seen = <bool>{};
    for (var i = 0; i < 80; i++) {
      final options = find.descendant(
        of: find.byType(PlayStream),
        matching: find.byType(PlayPiece),
      );
      if (options.evaluate().isEmpty) break;
      final before = frame?.verdict;
      await tap(options, 200, i % 2);
      final track = find.byType(StreamTrack).evaluate().firstOrNull?.widget;
      final right = track is StreamTrack
          ? track.marks.lastOrNull
          : frame?.verdict;
      if (right != null && seen.add(right)) {
        if (track == null) await run(300);
        await shot(right ? 'right' : 'wrong');
      }
      if (before == null && frame?.verdict != null && track == null) {
        if (find.byType(StreamReview).evaluate().isNotEmpty) break;
        await next();
        await tap(find.text(copy.attentionSwitchShow), 120);
      }
    }
    await run(400);
    await shot('review');
    for (
      var i = 0;
      i < 200 && find.byType(PlayResult).evaluate().isEmpty;
      i++
    ) {
      if (await tap(find.text(copy.timedChoiceStart), 80)) continue;
      final options = find.descendant(
        of: find.byType(PlayStream),
        matching: find.byType(PlayPiece),
      );
      if (frame?.verdict != null || options.evaluate().isEmpty) {
        await next();
      } else {
        await tap(options, 40, i % 2);
      }
    }
    await run(2500);
    await shot('result');
  }

  /// The run behind a board that buffers its input.
  T state<T>() =>
      tester
              .widget<BufferedRoundInput>(find.byType(BufferedRoundInput).first)
              .run
          as T;

  Finder get cells => find.descendant(
    of: find.byType(PlayCells),
    matching: find.byType(GestureDetector),
  );

  Future<void> _grid() async {
    await shot('play');
    Future<void> apply(List<String> actions) async {
      for (final action in actions) {
        final code = action.codeUnitAt(0);
        if (code < 112) {
          await tap(cells, 60, code - 48);
        } else {
          await tap(
            find.descendant(
              of: find.byType(PlayPad),
              matching: find.byType(PlayPiece),
            ),
            60,
            code - 112 == 0 ? 0 : code - 113,
          );
        }
      }
    }

    var actions = solveActions(state<GridPuzzleRun>());
    final half = actions.length ~/ 2;
    await apply(actions.take(half).toList());
    await run(700);
    await shot('mid');
    await tap(find.text(copy.gridHint), 300);
    await shot('hint');
    await apply(actions.skip(half).toList());
    await tap(find.text(copy.gridCheck), id == 'LOG21' ? 1500 : 900);
    await shot('right');
    await run(1400);
    await next();
    await run(500);
    actions = solveActions(state<GridPuzzleRun>());
    await apply(actions.take(actions.length * 2 ~/ 3).toList());
    await tap(find.text(copy.gridCheck), 1000);
    await shot('wrong');
    await next();
    await run(1500);
    await shot('result');
  }

  Finder get pad => find.descendant(
    of: find.byType(PlayPad),
    matching: find.byType(PlayPiece),
  );

  Future<void> _end() async {
    await run(2500);
    await shot('result');
  }

  Future<void> _knight() async {
    await shot('play');
    final path = state<KnightsTourRun>().puzzle.witness;
    for (final (i, cell) in path.skip(1).indexed) {
      await tap(cells, 60, _cellAt(cell, state<KnightsTourRun>().puzzle));
      if (i == 5) {
        await run(400);
        await shot('mid');
      }
    }
    await run(700);
    await shot('right');
  }

  /// Bare cells have no detector.
  int _cellAt(int cell, KnightsTourPuzzle puzzle) => [
    for (var i = 0; i < cell; i++)
      if (puzzle.open.contains(i)) i,
  ].length;

  Future<void> _spatial() async {
    await shot('play');
    Future<void> solve(List<int> places) async {
      for (final (object, cell) in places.indexed) {
        await tap(pad, 80, object);
        await tap(cells, 80, cell);
      }
    }

    await solve(state<SpatialGridRun>().puzzle.solution);
    await shot('mid');
    await tap(find.text(copy.spatialGridCheck), 900);
    await shot('right');
    await run(1600);
    final solution = state<SpatialGridRun>().puzzle.solution;
    await solve([...solution.skip(1), solution.first]);
    await tap(find.text(copy.spatialGridCheck), 900);
    await shot('wrong');
  }

  Future<void> _primes() async {
    await shot('play');
    Finder card(int i) => find
        .descendant(of: find.byType(PlayGrid), matching: find.byType(PlayPiece))
        .at(i);
    for (final (round, name) in ['right', 'wrong'].indexed) {
      final panel = state<PrimeHunterRun>().panel;
      for (final i in panel.primes.skip(round)) {
        await tap(card(i), 80);
      }
      if (round == 1) {
        await tap(
          card(
            [
              for (var i = 0; i < panel.values.length; i++)
                if (!panel.primes.contains(i)) i,
            ].first,
          ),
          80,
        );
      }
      final factor = [
        for (var i = 0; i < panel.factors.length; i++)
          if (panel.proves(panel.factors[i]) == (round == 0)) i,
      ].first;
      await tap(pad, 300, factor);
      if (round == 0) await shot('mid');
      await tap(find.text(copy.primeHunterCheck), 1000);
      await shot(name);
      await next();
      await run(500);
    }
  }

  Future<void> _matrix() async {
    await shot('play');
    for (final name in ['right', 'wrong']) {
      final panel = state<MathMatrixRun>().panel;
      for (final (i, cell) in panel.holes.indexed) {
        await tap(cells, 80, cell);
        final value =
            panel.solution[cell] + (name == 'wrong' && i == 0 ? 1 : 0);
        for (final digit in '$value'.split('')) {
          if (digit == '-') {
            await tap(find.text('±'), 80);
          } else {
            await tap(
              find.descendant(
                of: find.byType(PlayPad),
                matching: find.text(digit),
              ),
              80,
            );
          }
        }
        if (i == 1 && name == 'right') await shot('mid');
      }
      await tap(find.text(copy.mathMatrixCheck), 1000);
      await shot(name);
      await run(1500);
      await next();
    }
  }

  Future<void> _merge() async {
    await shot('play');
    for (var i = 0; i < 400 && frame?.verdict == null; i++) {
      final before = tester.widgetList(pad).length;
      if (before == 0) break;
      await tap(pad, 40, i % 7 == 6 ? before - 1 : i % 2 % before);
      if (i == 60) {
        await run(200);
        await shot('mid');
      }
    }
    await run(900);
    await shot(frame?.verdict == true ? 'right' : 'wrong');
    await next();
    await _end();
  }

  Future<void> _lights() async {
    await shot('play');
    List<int> answer() {
      final run = id == 'PRB15' ? null : state<LightsOutRun>().board;
      final board = id == 'PRB15' ? state<LimitedMovesRun>().board : null;
      final n = run?.size ?? board!.size;
      final start = run?.lights ?? board!.lit;
      for (var bits = 0; bits < 1 << (n * n); bits++) {
        final lit = [...start];
        for (var i = 0; i < n * n; i++) {
          if (bits >> i & 1 == 0) continue;
          for (final (dr, dc) in [(0, 0), (0, 1), (1, 0), (0, -1), (-1, 0)]) {
            final r = i ~/ n + dr, c = i % n + dc;
            if (r < 0 || c < 0 || r >= n || c >= n) continue;
            lit[r * n + c] = !lit[r * n + c];
          }
        }
        if (!lit.contains(true)) {
          return [
            for (var i = 0; i < n * n; i++)
              if (bits >> i & 1 == 1) i,
          ];
        }
      }
      return const [];
    }

    final presses = answer();
    for (final (i, cell) in presses.indexed) {
      await tap(cells, 80, cell);
      if (i == 0) {
        await run(300);
        await shot('mid');
      }
    }
    await run(500);
    await shot('right');
    await run(1500);
    if (id == 'PRB15') {
      await tap(find.text(copy.sokobanGiveUp), 900);
    } else {
      for (var i = 0; i < 60 && frame?.verdict == null; i++) {
        await tap(cells, 40, 0);
      }
      await run(700);
    }
    await shot('wrong');
  }

  Future<void> _mosaic() async {
    await shot('play');
    for (final name in ['right', 'wrong']) {
      final puzzle = state<MosaicMatchRun>().puzzle;
      final n = puzzle.size * puzzle.size;
      for (var i = 0; i < n; i++) {
        while (state<MosaicMatchRun>().tiles[i] != puzzle.goal[i]) {
          await tap(cells, 60, n + i);
        }
        if (i == n ~/ 2) await shot('mid');
      }
      if (name == 'wrong') await tap(cells, 60, n + 4);
      await tap(find.text(copy.mosaicMatchCheck), 1000);
      await shot(name);
      await run(1500);
    }
  }

  Finder get pieces => find.descendant(
    of: find.byType(PlayGrid),
    matching: find.byType(PlayPiece),
  );

  /// Marks every target, then all but one and an extra.
  Future<void> _marks(String check) async {
    await shot('play');
    for (final (round, name) in ['right', 'wrong'].indexed) {
      final now = state<RoundRun>();
      final (targets, count) = switch (now) {
        FocusTargetRun() => (now.puzzle.targets, now.puzzle.tiles.length),
        VisualFilterRun() => (now.panel.matches, now.panel.tiles.length),
        _ => throw StateError(id),
      };
      final other = [
        for (var i = 0; i < count; i++)
          if (!targets.contains(i)) i,
      ];
      for (final (k, i) in [
        ...targets.skip(round),
        if (round == 1) other.first,
      ].indexed) {
        await tap(pieces, 60, i);
        if (k == 1 && round == 0) {
          await run(400);
          await shot('mid');
        }
      }
      await tap(find.text(check), 1000);
      await shot(name);
      if (round == 0) await next();
      await run(900);
    }
  }

  Future<void> _search() async {
    await shot('play');
    for (final (round, name) in ['right', 'wrong'].indexed) {
      final answer = find
          .byType(PlayGrid)
          .evaluate()
          .map((e) => (e.widget as PlayGrid))
          .single;
      final n = answer.count;
      // The label of the right piece is known from the sample's.
      String? places(String label) =>
          RegExp(r'\d+(, \d+)+').allMatches(label).lastOrNull?.group(0);
      final sample = places(
        tester.widget<SampleBoard>(find.byType(SampleBoard)).label!,
      );
      final at = [
        for (var i = 0; i < n; i++)
          if (places(tester.widget<PlayPiece>(pieces.at(i)).label!) == sample)
            i,
      ].first;
      await tap(pieces, 600, round == 0 ? at : (at + 1) % n);
      await shot(name);
      if (round == 0) await next();
      await run(900);
    }
  }

  Future<void> _scanner() async {
    await shot('ready');
    await tap(find.text(copy.symbolScannerBegin), 300);
    await shot('play');
    final lines = state<SymbolScannerRun>().panel.lines;
    for (final (i, line) in lines.indexed) {
      for (var k = 0; k < line.glyphs.length; k++) {
        final target = line.glyphs[k] == state<SymbolScannerRun>().panel.cue;
        if (i == 1 ? k == 0 || target && k > 3 : target) {
          await tap(pieces, 40, k);
        }
      }
      if (i == 2) await shot('mid');
      await tap(
        find.text(
          i + 1 == lines.length
              ? copy.symbolScannerCheck
              : copy.symbolScannerNext,
        ),
        200,
      );
    }
    await run(600);
    await shot('wrong');
  }

  Future<void> _digits(String value) async {
    for (final digit in value.split('')) {
      await tap(
        find.descendant(of: find.byType(PlayPad), matching: find.text(digit)),
        80,
      );
    }
  }

  Future<void> _counting() async {
    await shot('ready');
    for (final (round, name) in ['right', 'wrong'].indexed) {
      await tap(find.text(copy.targetCountingShow), 300);
      if (round == 0) await shot('play');
      if (frame?.hud.time == null) {
        await tap(find.text(copy.targetCountingHide), 300);
      } else {
        await run(6000);
      }
      final count = state<TargetCountingRun>().puzzle.count;
      await _digits('${count + round}');
      if (round == 0) await shot('mid');
      await tap(find.text(copy.targetCountingCheck), 900);
      await shot(name);
      if (round == 0) await run(2200);
    }
  }

  Future<void> _guess() async {
    Future<void> word(List<String> letters) async {
      for (final letter in letters) {
        await tap(
          find.descendant(
            of: find.byType(PlayPad),
            matching: find.text(letter.toUpperCase()),
          ),
          60,
        );
      }
    }

    await shot('play');
    final run0 = state<WordGuessRun>();
    final others = [
      for (final w in WordBoard.lexicon(run0.deck.language))
        if (w.characters.length == run0.deck.length) w,
    ];
    await word(others[20].characters.toList());
    await tap(find.text(copy.wordGuessEnter), 900);
    await word(others[90].characters.toList());
    await tap(find.text(copy.wordGuessEnter), 900);
    await word(others[60].characters.take(2).toList());
    await shot('mid');
    for (var i = 0; i < 2; i++) {
      await tap(find.bySemanticsLabel(copy.wordGuessDelete), 60);
    }
    await word(run0.answerLetters);
    await tap(find.text(copy.wordGuessEnter), 1100);
    await shot('right');
    await run(1500);
    for (var i = 0; i < 8 && frame?.verdict == null; i++) {
      await word(others[(i * 37) % others.length].characters.toList());
      await tap(find.text(copy.wordGuessEnter), 300);
    }
    await run(900);
    await shot('wrong');
  }

  Future<void> _subtract() async {
    await shot('play');
    await tap(pieces, 700, 0);
    await shot(frame?.verdict == true ? 'right' : 'wrong');
    await next();
    for (var i = 1; i < 6; i++) {
      await tap(pieces, 700, i % 4);
      await shot(frame?.verdict == true ? 'right' : 'wrong');
      await next();
    }
  }

  /// Types the answer a [NumberStage] is waiting for, then a wrong one.
  Future<void> _numbers() async {
    await shot('ready');
    await tap(find.text(copy.mathSprintStart), 300);
    Future<void> cues() async {
      for (var i = 0; i < 12; i++) {
        if (find.byType(NumberStage).evaluate().isNotEmpty) return;
        if (!await tap(find.text(copy.mentalArithmeticNext), 200)) {
          await tap(find.text(copy.mentalArithmeticAnswerNow), 200);
        }
      }
    }

    await shot('play');
    await cues();
    final checks = {
      copy.check,
      copy.divisionMasterCheck,
      copy.missingNumberCheck,
      copy.percentageChallengeCheck,
      copy.mentalArithmeticCheck,
      copy.ratioPuzzleCheck,
      copy.financialMathCheck,
      copy.mathSprintSubmit,
    };
    List<String> answers() {
      final now = tester.widget<NumberStage>(find.byType(NumberStage)).run;
      return switch (now) {
        MultiplicationRun() => ['${now.question.answer}'],
        DivisionMasterRun() => [
          '${now.question.quotient}',
          if (now.question.requestsRemainder) '${now.question.remainder}',
        ],
        MissingNumberRun() => ['${now.question.answer}'],
        PercentageChallengeRun() => [
          PercentageChallengeRun.format(now.question.roundedHundredths, '.'),
        ],
        MentalArithmeticRun() => ['${now.chain.answer}'],
        RatioPuzzleRun() => [for (final a in now.board.answers) '$a'],
        FinancialMathRun() => [(now.question.cents / 100).toStringAsFixed(2)],
        MathSprintRun() => ['${now.problem.answer}'],
        _ => throw StateError(id),
      };
    }

    for (final (round, name) in ['right', 'wrong'].indexed) {
      await cues();
      for (final (i, value) in answers().indexed) {
        if (i > 0) {
          final slot = tester
              .widget<NumberStage>(find.byType(NumberStage))
              .slots[i];
          slot.onTap?.call();
          await run(200);
        }
        final sign = value.startsWith('-');
        for (final c in (round == 1 ? '1$value' : value).split('')) {
          final label = switch (c) {
            '-' => null,
            '.' => copy.percentageChallengeSeparator,
            _ => c,
          };
          if (label != null) {
            await tap(
              find.descendant(
                of: find.byType(PlayPad),
                matching: find.text(label),
              ),
              60,
            );
          }
        }
        if (sign) await tap(find.text('±'), 60);
      }
      if (round == 0) await shot('mid');
      for (final label in checks) {
        if (await tap(find.text(label), 900)) break;
      }
      await shot(name);
      if (round == 0) await next();
      await run(900);
    }
  }

  Future<void> _words() async {
    await shot('ready');
    await tap(pieces, 700, 0);
    await shot('play');
    for (var i = 0; i < 6; i++) {
      await tap(pieces, 900, i % 3);
      await shot(frame?.verdict == true ? 'right' : 'wrong');
      await next();
      await run(300);
    }
  }

  Future<void> _crossword() async {
    await shot('play');
    Future<void> fill({required bool wrong}) async {
      final puzzle = state<MiniCrosswordRun>().puzzle;
      for (var k = 0; k < puzzle.entries.length; k++) {
        await tap(
          find.descendant(
            of: find.byType(PlayPad),
            matching: find.text('${k + 1}'),
          ),
          80,
        );
        for (var guard = 0; guard < 12; guard++) {
          final now = state<MiniCrosswordRun>();
          final cell = now.entry.cells
              .where((c) => !now.fills.containsKey(c))
              .firstOrNull;
          if (cell == null) break;
          var letter = now.puzzle.solution[cell]!;
          if (wrong && k == 0 && guard == 0) {
            letter = now.keyboard.firstWhere((l) => l != letter);
          }
          await tap(
            find.descendant(
              of: find.byType(PlayPad),
              matching: find.text(letter.toUpperCase()),
            ),
            60,
          );
        }
        if (k == 1 && !wrong) await shot('mid');
      }
      await tap(find.text(copy.miniCrosswordCheck), 1100);
    }

    await fill(wrong: false);
    await shot('right');
    await next();
    await run(800);
    await run(1500);
    await again();
    await fill(wrong: true);
    await shot('wrong');
  }

  Finder slotPiece(int i) => find.descendant(
    of: find.byType(PlaySlots),
    matching: find.byWidgetPredicate(
      (w) => w is PlayMover && w.key == ValueKey(i),
    ),
  );

  Future<void> _anagram() async {
    await shot('play');
    for (final (round, name) in ['right', 'wrong'].indexed) {
      final puzzle = state<AnagramRun>().puzzle;
      final word = puzzle.answers.first.characters.toList();
      final used = <int>{};
      final order = [
        for (final letter in word)
          () {
            final i = [
              for (var k = 0; k < puzzle.tiles.length; k++)
                if (puzzle.tiles[k].toLowerCase() == letter.toLowerCase() &&
                    !used.contains(k))
                  k,
            ].first;
            used.add(i);
            return i;
          }(),
      ];
      for (final (k, i)
          in (round == 0 ? order : order.reversed.toList()).indexed) {
        await tap(slotPiece(i), 80);
        if (k == 1 && round == 0) {
          await run(300);
          await shot('mid');
        }
      }
      await tap(find.text(copy.anagramCheck), 1000);
      await shot(name);
      if (round == 0) await next();
      await run(900);
    }
  }

  Future<void> _sentence() async {
    await shot('ready');
    await tap(pieces, 700, 0);
    await shot('play');
    for (final (round, name) in ['right', 'wrong'].indexed) {
      final puzzle = state<SentenceOrderRun>().puzzle;
      final used = <int>{};
      final order = [
        for (final part in puzzle.item.orders.first)
          () {
            final i = [
              for (var k = 0; k < puzzle.shuffled.length; k++)
                if (puzzle.shuffled[k] == part && !used.contains(k)) k,
            ].first;
            used.add(i);
            return i;
          }(),
      ];
      for (final (k, i)
          in (round == 0 ? order : order.reversed.toList()).indexed) {
        await tap(slotPiece(i), 100);
        if (k == 1 && round == 0) {
          await run(300);
          await shot('mid');
        }
      }
      await tap(find.text(copy.sentenceOrderCheck), 1000);
      await shot(name);
      if (round == 0) await next();
      await run(900);
    }
  }

  Future<void> _equation() async {
    await shot('play');
    for (final (round, name) in ['right', 'wrong'].indexed) {
      final puzzle = state<EquationBuilderRun>().puzzle;
      final example = [...puzzle.example];
      if (round == 1) {
        final a = example.first;
        example.first = example[puzzle.leftLength];
        example[puzzle.leftLength] = a;
      }
      for (final (slot, tile) in example.indexed) {
        tester.widget<PlaySlots>(find.byType(PlaySlots)).onDrop!(tile, slot);
        await run(300);
        if (slot == 1 && round == 0) await shot('mid');
      }
      await tap(find.text(copy.equationBuilderCheck), 1000);
      await shot(name);
      if (round == 0) await next();
      await run(900);
    }
  }

  Future<void> _order() async {
    await shot('play');
    void move(int from, int to) =>
        tester.widget<PlayOrder>(find.byType(PlayOrder)).onMove!(from, to);
    Future<void> sort() async {
      for (var guard = 0; guard < 60; guard++) {
        final now = tester
            .widget<BufferedRoundInput>(find.byType(BufferedRoundInput).first)
            .run;
        final order = switch (now) {
          NumberSortingRun() => now.order,
          OrderPuzzleRun() => now.order,
          _ => throw StateError(id),
        };
        bool before(int a, int b) => switch (now) {
          NumberSortingRun() => now.board[a].compareValue(now.board[b]) <= 0,
          OrderPuzzleRun() =>
            now.puzzle.example.indexOf(a) <= now.puzzle.example.indexOf(b),
          _ => true,
        };
        final at = [
          for (var i = 0; i + 1 < order.length; i++)
            if (!before(order[i], order[i + 1])) i,
        ].firstOrNull;
        if (at == null) return;
        move(at, at + 1);
        await run(120);
      }
    }

    final check = id == 'MAT14'
        ? copy.numberSortingCheck
        : copy.orderPuzzleCheck;
    await sort();
    await run(300);
    await shot('mid');
    await tap(find.text(check), 1000);
    await shot('right');
    await next();
    await run(900);
    await sort();
    move(0, 2);
    await run(300);
    await tap(find.text(check), 1000);
    await shot('wrong');
  }

  Future<void> _groups() async {
    await shot('play');
    Future<void> pick(List<int> tiles) async {
      final puzzle = state<FourGroupsRun>().puzzle;
      for (final t in tiles) {
        await tap(find.text(puzzle.tiles[t].toUpperCase()), 60);
      }
      await tap(find.text(copy.fourGroupsSubmit), 900);
    }

    List<int> group(int g) {
      final puzzle = state<FourGroupsRun>().puzzle;
      return [
        for (var t = 0; t < puzzle.tiles.length; t++)
          if (puzzle.groupOf(puzzle.tiles[t]) == g) t,
      ];
    }

    await pick(group(0));
    final a = group(1), b = group(2);
    await pick([...a.take(3), b.first]);
    await shot('mid');
    await tap(
      find.text(state<FourGroupsRun>().puzzle.tiles[b.first].toUpperCase()),
      60,
    );
    await tap(
      find.text(state<FourGroupsRun>().puzzle.tiles[a.last].toUpperCase()),
      60,
    );
    await tap(find.text(copy.fourGroupsSubmit), 900);
    for (var i = 0; i < 6 && frame?.verdict == null; i++) {
      final now = state<FourGroupsRun>();
      for (final t in [...now.selected]) {
        await tap(find.text(now.puzzle.tiles[t].toUpperCase()), 60);
      }
      final c = group(2), d = group(3);
      await pick([...c.take(2 + i % 2), ...d.skip(i ~/ 2).take(2 - i % 2)]);
    }
    await run(600);
    await shot('wrong');
  }

  Future<void> _trim() async {
    await shot('play');
    for (var i = 0; i < 5; i++) {
      await tap(find.byType(PlayPiece), 800, i);
      await shot(frame?.verdict == true ? 'right' : 'wrong');
      await next();
      await run(700);
    }
  }

  Future<void> _hive() async {
    await shot('play');
    final now = state<LetterHiveRun>();
    final words = (now.hive.words.toList()
      ..sort((a, b) => b.length.compareTo(a.length)));
    Future<void> type(String word) async {
      for (final letter in word.characters) {
        await tap(
          find
              .bySemanticsLabel(copy.wordGuessKey(letter.toUpperCase()))
              .hitTestable(),
          60,
        );
        if (letter == now.hive.centre) {
          await tap(
            find.bySemanticsLabel(copy.letterHiveCentre(letter.toUpperCase())),
            60,
          );
        }
      }
    }

    await type(words.first);
    await tap(find.text(copy.wordGuessEnter), 400);
    await type(words[1]);
    await tap(find.text(copy.wordGuessEnter), 400);
    await type(words[2]);
    await shot('mid');
    await tap(find.text(copy.wordGridFinish), 900);
    await shot('wrong');
  }

  Future<void> _target() async {
    await shot('play');
    Future<void> merge(int a, int b, int op) async {
      await tap(pieces, 80, a);
      await tap(pieces, 80, b);
      await tap(pad, 200, op);
    }

    // The example of the round, step by step.
    Future<void> solve(TargetExpression e) async {
      final steps = <TargetExpression>[];
      void walk(TargetExpression e) {
        if (e.isLeaf) return;
        walk(e.left!);
        walk(e.right!);
        steps.add(e);
      }

      walk(e);
      for (final (k, step) in steps.indexed) {
        final now = state<TargetNumberRun>();
        int lane(TargetExpression e) =>
            now.lanes.indexWhere((l) => l != null && l.label == e.label);
        final a = lane(step.left!), b = lane(step.right!);
        final live = [
          for (final (i, l) in now.lanes.indexed)
            if (l != null) i,
        ];
        await tap(pieces, 80, live.indexOf(a));
        await tap(pieces, 80, live.indexOf(b));
        if (k == 1) await shot('mid');
        await tap(
          pad,
          200,
          now.puzzle.tier.operators.toList().indexOf(step.operator!),
        );
      }
    }

    await solve(state<TargetNumberRun>().puzzle.witness);
    await tap(find.text(copy.targetNumberCheck), 900);
    await shot('right');
    await run(2400);
    for (var i = 0; i < 5 && state<TargetNumberRun>().remaining > 1; i++) {
      await merge(0, 1, 0);
    }
    await tap(find.text(copy.targetNumberCheck), 900);
    await shot('wrong');
  }

  Future<void> _make() async {
    await shot('play');
    for (var i = 0; i < 5; i++) {
      await tap(pieces, 800, i % 3);
      await shot(frame?.verdict == true ? 'right' : 'wrong');
      await next();
      await run(700);
    }
  }

  Future<void> _constraint() async {
    await shot('play');
    for (final (round, name) in ['right', 'wrong'].indexed) {
      final positions = state<ConstraintPuzzleRun>().puzzle.positions;
      for (final (item, slot) in positions.indexed) {
        tester.widget<PlaySlots>(find.byType(PlaySlots)).onDrop!(
          item,
          round == 0 ? slot : (slot + (slot < 2 ? 1 - 2 * slot : 0)),
        );
        await run(300);
        if (item == 1 && round == 0) await shot('mid');
      }
      await tap(find.text(copy.constraintPuzzleCheck), 1000);
      await shot(name);
      if (round == 0) await next();
      await run(900);
    }
  }

  Future<void> _code() async {
    await shot('play');
    Future<void> guess(String code) async {
      for (final letter in code.split('')) {
        await tap(
          find.descendant(
            of: find.byType(PlayPad),
            matching: find.text(letter.toUpperCase()),
          ),
          60,
        );
      }
      if (code == 'abc') await shot('mid');
      await tap(find.text(copy.codeBreakerSubmit), 300);
    }

    final secret = state<CodeBreakerRun>().puzzle.secret;
    await guess('abc');
    await guess('bcd');
    await guess(secret);
    await run(900);
    await shot('right');
    await tap(find.text(copy.viewResults), 900);
    await run(1500);
    await again();
    for (var i = 0; i < 5; i++) {
      await guess(
        state<CodeBreakerRun>().puzzle.secret == 'dcb' ? 'abd' : 'dcb',
      );
    }
    await run(900);
    await shot('wrong');
  }

  Future<void> _design() async {
    await shot('play');
    for (final (round, name) in ['right', 'wrong'].indexed) {
      final puzzle = state<ShapeDeductionRun>().puzzle;
      for (var t = 0; t < puzzle.tier.traits; t++) {
        final value =
            (puzzle.target[t] + (t < 2 ? round : 0)) % puzzle.tier.options;
        await tap(pad, 100, t * puzzle.tier.options + value);
        if (t == 1 && round == 0) await shot('mid');
      }
      await tap(find.text(copy.shapeDeductionCheck), 1000);
      await shot(name);
      if (round == 0) await next();
      await run(900);
    }
  }

  Future<void> _domino() async {
    await shot('play');
    for (final (round, name) in ['right', 'wrong'].indexed) {
      final puzzle = state<DominoLogicRun>().puzzle;
      final cells = puzzle.tier.rows * puzzle.tier.columns;
      // Any cover of the board, tried against the rules.
      Map<int, (int, int)>? found;
      final values = List<int?>.filled(cells, null);
      bool place(int tile, Map<int, (int, int)> done) {
        final free = values.indexOf(null);
        if (free < 0) {
          final ok =
              puzzle.anchors.entries.every((e) => values[e.key] == e.value) &&
              puzzle.edges.every(
                (e) => (values[e.first] == values[e.second]) == e.equal,
              );
          if (ok == (round == 0)) found = {...done};
          return found != null;
        }
        for (final (t, pips) in puzzle.tiles.indexed) {
          if (done.containsKey(t)) continue;
          for (final to in [
            if (free % puzzle.tier.columns < puzzle.tier.columns - 1) free + 1,
            if (free + puzzle.tier.columns < cells) free + puzzle.tier.columns,
          ]) {
            if (values[to] != null) continue;
            for (final flip in [false, true]) {
              values[free] = flip ? pips.$2 : pips.$1;
              values[to] = flip ? pips.$1 : pips.$2;
              done[t] = flip ? (to, free) : (free, to);
              if (place(tile + 1, done)) return true;
              done.remove(t);
              values[free] = values[to] = null;
            }
          }
        }
        return false;
      }

      place(0, {});
      final steps = found!.entries.toList();
      for (final (k, e) in steps.indexed) {
        await tap(pad, 80, e.key);
        await tap(cell(e.value.$1), 80);
        if (k == 1 && round == 0) await shot('mid');
        await tap(cell(e.value.$2), 200);
      }
      await tap(find.text(copy.dominoLogicCheck), 1000);
      await shot(name);
      if (round == 0) await next();
      await run(900);
    }
  }

  Finder cell(int i) => find
      .descendant(
        of: find.byType(PlayCells),
        matching: find.byType(GestureDetector),
      )
      .at(i);

  Future<void> _sorting() async {
    await shot('play');
    for (final (round, name) in ['right', 'wrong'].indexed) {
      final puzzle = state<PatternSortingRun>().puzzle;
      Object key(FlashCard card) => switch (puzzle.attribute) {
        FlashAttribute.shape => card.shape.index,
        FlashAttribute.colour => card.colour,
        FlashAttribute.count => card.count,
      };
      final keys = {for (final card in puzzle.cards) key(card)}.toList();
      for (final (i, card) in puzzle.cards.indexed) {
        final group = keys.indexOf(key(card));
        for (var k = 0; k <= (group + (i < 2 ? round : 0)); k++) {
          await tap(pieces, 60, i);
        }
        if (i == 2 && round == 0) await shot('mid');
      }
      await tap(find.text(copy.patternSortingCheck), 1000);
      await shot(name);
      if (round == 0) await next();
      await run(900);
    }
  }

  Future<void> _recall() async {
    await shot('play');
    final words = studied;
    await tap(find.text(copy.wordRecallHide), 300);
    await shot('ready');
    // The higher tiers wait longer before the words may be typed.
    for (var i = 0; i < 60; i++) {
      await tap(find.text(copy.wordRecallStart), 400);
      if (find.byType(TextField).evaluate().isNotEmpty) break;
      await run(1000);
    }
    for (final word in [...words.take(2), 'abc']) {
      await tester.enterText(find.byType(TextField), word);
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await run(300);
    }
    await shot('mid');
    await tap(find.text(copy.wordRecallGrade), 900);
    await shot('wrong');
  }

  /// The words on the study board.
  List<String> get studied =>
      tester.widget<PlayFlow>(find.byType(PlayFlow)).texts;
}
