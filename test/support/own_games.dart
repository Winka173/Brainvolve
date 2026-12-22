import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/games/attention/color_conflict_rules.dart';
import 'package:cognivia/games/framework/play/play.dart';
import 'package:cognivia/games/language/letter_board.dart';
import 'package:cognivia/games/logic/deduction_cards_rules.dart';
import 'package:cognivia/games/logic/detective_logic_content.dart';
import 'package:cognivia/games/logic/detective_logic_rules.dart';
import 'package:cognivia/games/logic/logic_gates_rules.dart';
import 'package:cognivia/games/logic/rule_discovery_rules.dart';
import 'package:cognivia/games/math/estimation_rules.dart';
import 'package:cognivia/games/math/number_balance_rules.dart';
import 'package:cognivia/games/logic/set_theory_rules.dart';
import 'package:cognivia/games/logic/truth_lies_rules.dart';
import 'package:cognivia/games/logic/logic_grid_rules.dart';
import 'package:cognivia/games/logic/mini_sudoku_rules.dart';
import 'package:cognivia/games/memory/sequence_recall_rules.dart';
import 'package:cognivia/games/patterns/beat_pad.dart';
import 'package:cognivia/games/patterns/drum_beat_rules.dart';
import 'package:cognivia/games/patterns/rhythm_pattern_rules.dart';
import 'package:cognivia/games/problem_solving/bridge_builder_rules.dart';
import 'package:cognivia/games/problem_solving/chain_reaction_rules.dart';
import 'package:cognivia/games/problem_solving/circuit_puzzle_rules.dart';
import 'package:cognivia/games/problem_solving/flight_path_rules.dart';
import 'package:cognivia/games/problem_solving/flow_network_rules.dart';
import 'package:cognivia/games/problem_solving/gear_puzzle_rules.dart';
import 'package:cognivia/games/problem_solving/link_board.dart';
import 'package:cognivia/games/problem_solving/number_link_rules.dart';
import 'package:cognivia/games/problem_solving/pipe_connect_rules.dart';
import 'package:cognivia/games/problem_solving/resource_planner_rules.dart';
import 'package:cognivia/games/problem_solving/route_optimizer_rules.dart';
import 'package:cognivia/games/problem_solving/sliding_puzzle_rules.dart';
import 'package:cognivia/games/problem_solving/sokoban_rules.dart';
import 'package:cognivia/games/problem_solving/tower_hanoi_rules.dart';
import 'package:cognivia/games/problem_solving/traffic_control_rules.dart';
import 'package:cognivia/games/problem_solving/unblock_rules.dart';
import 'package:cognivia/games/spatial/maze_navigation_rules.dart';
import 'package:cognivia/games/spatial/tower_stack_rules.dart';
import 'package:cognivia/games/speed/reaction_tap_rules.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'machines.dart';
import 'scenes.dart';
import 'play_games.dart' show choiceScreen;

/// Machines and yards: drawn boards that are set or moved in.
const machineGames = [
  'PRB01', 'PRB03', 'PRB04', 'PRB05', 'PRB06', 'PRB07', 'PRB08', 'PRB09', //
  'PRB10', 'PRB11', 'PRB12', 'PRB13', 'PRB14', 'PRB17', 'PRB18', //
];

/// Games that run their own stages inside the play frame.
const ownGames = [
  'MEM02', 'MEM03', 'SPD01', 'MAT01', 'ATT02', 'SPA01', 'PAT01', //
  'MUL01', 'LOG01', 'LOG06', 'PRB02', //
  'LOG05', 'LOG11', 'LOG14', //
  'LOG09', 'LOG13', 'LOG19', 'LOG20', 'MAT05', 'MAT11', 'ATT07', //
  ...machineGames,
  ...sceneGames,
];

/// Plays one of [ownGames] through its screen, far enough to see every state,
/// and calls [shot] at each.
class OwnDriver {
  OwnDriver(
    this.tester,
    this.copy,
    this.store, {
    required this.id,
    required this.shot,
    this.tier = 0,
  });

  final WidgetTester tester;
  final AppLocalizations copy;
  final MemorySqlStore store;
  final String id;
  final int tier;
  final Future<void> Function(String name) shot;

  Future<void> wait([int ms = 1000]) async {
    for (var t = 0; t < ms; t += 50) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  Future<void> press(Finder finder, [int ms = 700]) async {
    await tester.ensureVisible(finder.first);
    await tester.pump();
    await tester.tap(finder.first);
    await wait(ms);
  }

  Finder get _button => find.descendant(
    of: find.byType(PlayFrame),
    matching: find.byType(FilledButton),
  );

  /// The frame's main button.
  Future<void> main([int ms = 700]) => press(_button.last, ms);

  Future<void> piece(int index, [int ms = 350]) =>
      press(find.byKey(ValueKey('recall-$index')), ms);

  PlayFrame get frame => tester.widget<PlayFrame>(find.byType(PlayFrame));

  /// Goes on after a verdict, by itself or by hand.
  Future<void> next() async {
    await wait(2200);
    if (find.byType(PlayFrame).evaluate().isNotEmpty && frame.verdict != null) {
      await main();
    }
  }

  Future<void> play() async {
    await wait();
    await shot('intro');
    await press(
      find.text(
        id == 'LOG06'
            ? copy.sudokuSize(SudokuSize.values[tier].side)
            : [copy.starter, copy.standard, copy.advanced][tier],
      ),
      200,
    );
    if (id == 'ATT02') await press(find.text(copy.colorTimed));
    if (id == 'MUL01' && tier > 0) await press(find.text(copy.dualTimed));
    await press(
      find.text(
        [
          copy.start,
          copy.colorStart,
          copy.patternStart,
          copy.dualStart,
          copy.logicStart,
        ].firstWhere((text) => find.text(text).evaluate().isNotEmpty),
      ),
    );
    switch (id) {
      case 'MEM02':
        await _sequence();
      case 'MEM03':
        await _cards();
      case 'SPD01':
        await _reaction();
      case 'MAT01':
        await _addition();
      case 'ATT02':
        await _colors();
      case 'LOG01':
        await _neighbours();
      case 'LOG06':
        await _sudoku();
      case 'PRB02':
        await _water();
      case 'LOG05' || 'LOG11' || 'LOG14' || 'MAT05':
        await _rounds();
      case 'LOG13' || 'LOG19' || 'LOG20':
        await _rounds();
      case _ when machineGames.contains(id):
        await _machine();
      case 'PAT16':
        await _drumming();
      case 'PAT04':
        await _pick(() async {
          final RhythmPatternRun run = await _run() as RhythmPatternRun;
          return (run.puzzle.answerIndex, run.puzzle.choices.length);
        });
      case 'SPA16':
        await _stack();
      case _ when sceneGames.contains(id):
        await _scene();
      case 'MUL01':
        await _dual();
      case 'LOG09' || 'ATT07' || 'MAT11':
        await _pick(() async {
          final dynamic run = await _run();
          final dynamic asked = run is EstimationRun
              ? run.question
              : run.puzzle;
          return (
            asked.answerIndex as int,
            run is EstimationRun
                ? run.question.options.length
                : asked.optionCount as int,
          );
        });
      case 'SPA01':
        await _pick(() async {
          final run = (await store.activeRotation())!.replay();
          return (run.puzzle.answerIndex, run.puzzle.options.length);
        });
      case 'PAT01':
        await _pick(() async {
          final run = (await store.activePattern())!.replay();
          return (run.puzzle.answerIndex, run.puzzle.options.length);
        });
    }
  }

  Future<void> _sequence() async {
    Future<SequenceRun> run() async =>
        ((await store.activeSequence()) ??
                (await store.latestSequenceResult()))!
            .replay();
    await main(300);
    await shot('play');
    var rounds = 0;
    while (find.byType(PlayFrame).evaluate().isNotEmpty) {
      while ((await run()).phase == SequencePhase.observe) {
        await main(300);
      }
      final cues = (await run()).sequence;
      final wrong = rounds == 1;
      for (final (i, cue) in cues.indexed) {
        await piece(wrong && i == 1 ? cue % 4 : cue - 1);
        if (i == 1) await shot('answer');
      }
      await main();
      expect(frame.verdict, !wrong);
      await shot(wrong ? 'wrong' : 'right');
      rounds++;
      await next();
    }
    await shot('result');
  }

  Future<void> _cards() async {
    final cards = (await store.activeCardMatch())!.replay().deck.cards;
    final other = cards.indexWhere((card) => card != cards.first);
    await piece(0);
    await shot('play');
    await piece(other, 500);
    await shot('wrong');
    await main();
    for (var i = 0; i < cards.length; i++) {
      final mate = cards.indexOf(cards[i], i + 1);
      if (mate < 0) continue;
      await piece(i);
      await piece(mate, 400);
      await shot(i == 0 ? 'pair' : 'pair2');
      if (find.byType(PlayFrame).evaluate().isNotEmpty &&
          frame.verdict == null) {
        await wait(700);
      }
    }
    expect(frame.verdict, isTrue);
    await shot('right');
    await next();
    await shot('result');
  }

  Future<void> _reaction() async {
    await shot('ready');
    final begin = find.text(copy.reactionBegin);
    await press(begin, 100);
    await shot('play');
    await press(find.text(copy.reactionWait), 400);
    expect(frame.verdict, isFalse);
    await shot('wrong');
    await main();
    for (var i = 1; i < ReactionTier.values[tier].rounds; i++) {
      await press(begin, 50);
      for (
        var t = 0;
        t < 400 && find.text(copy.reactionGo).evaluate().isEmpty;
        t++
      ) {
        await tester.pump(const Duration(milliseconds: 20));
      }
      await tester.pump(const Duration(milliseconds: 287));
      await shot('go');
      await press(find.text(copy.reactionGo), 500);
      expect(frame.verdict, isTrue);
      await shot('right');
      await next();
    }
    await shot('result');
  }

  Future<void> _addition() async {
    final questions = (await store.activeAddition())!.replay().deck.questions;
    for (final (i, question) in questions.indexed) {
      final text = '${question.answer + (i == 1 ? 1 : 0)}';
      for (final digit in text.split('')) {
        await press(
          find.descendant(of: find.byType(PlayPad), matching: find.text(digit)),
          200,
        );
      }
      await shot('play');
      i == 2 ? await press(find.text(copy.addSkip)) : await main();
      expect(frame.verdict, i != 1 && i != 2);
      await shot(
        i == 1
            ? 'wrong'
            : i == 2
            ? 'skipped'
            : 'right',
      );
      await next();
    }
    await shot('result');
  }

  /// One picture of several; the second round goes wrong.
  Future<void> _pick(Future<(int, int)> Function() question) async {
    for (var round = 0; find.byType(PlayFrame).evaluate().isNotEmpty; round++) {
      final (answer, count) = await question();
      await shot('play');
      final wrong = round == 1;
      await press(
        find.byKey(ValueKey('pick-${wrong ? (answer + 1) % count : answer}')),
      );
      expect(frame.verdict, !wrong);
      await shot(wrong ? 'wrong' : 'right');
      await next();
    }
    await shot('result');
  }

  Future<void> _colors() async {
    final deck = (await store.activeColor())!.replay().deck;
    Finder option(ColorInk color) =>
        find.byKey(ValueKey('color-answer-${color.name}'));
    for (final (i, prompt) in deck.prompts.indexed) {
      await shot(i == 1 ? 'play2' : 'play');
      if (i == 2) {
        await wait(deck.tier.deadlineMs + 200);
        await shot('late');
      } else {
        await press(
          option(
            i == 1
                ? deck.palette.firstWhere((ink) => ink != prompt.correct)
                : prompt.correct,
          ),
          400,
        );
        await shot(i == 1 ? 'wrong' : 'right');
      }
      expect(frame.verdict, i != 1 && i != 2);
      await next();
    }
    await shot('result');
  }

  Future<void> _dual() async {
    final trials = (await store.activeDual())!.replay().trials;
    for (final (i, cue) in trials.indexed) {
      await shot(i == 0 ? 'waiting' : 'later');
      await wait(900);
      await shot('play');
      final odd = cue.number.isOdd, same = cue.target == cue.signal;
      await press(
        find.text(odd == (i != 1) ? copy.dualOdd : copy.dualEven),
        300,
      );
      await shot('half');
      await press(find.text(same ? copy.dualMatch : copy.dualDifferent), 500);
      expect(frame.verdict, i != 1);
      await shot(i == 1 ? 'wrong' : 'right');
      await next();
    }
    await shot('result');
  }

  Future<void> _neighbours() async {
    final session = (await store.activeLogic())!;
    final right = LogicPuzzle.generate(
      seed: session.seed,
      tier: session.tier,
    ).solution;
    Future<void> put(String field, int row, int value) async {
      await press(find.byKey(ValueKey('logic-$field-$row')), 200);
      await press(find.byKey(ValueKey('logic-option-$value')), 300);
    }

    await shot('play');
    final count = right.houses.length;
    for (var row = 0; row < count; row++) {
      await put('house', row, right.houses[row]);
      await put('pet', row, right.pets[row < 2 ? 1 - row : row]);
      if (row == 1) await shot('answer');
    }
    await main();
    await shot('wrong');
    await put('pet', 0, right.pets[0]);
    await main();
    expect(frame.verdict, isTrue);
    await shot('right');
    await next();
    await shot('result');
  }

  Future<void> _sudoku() async {
    final run = (await store.activeSudoku())!.replay();
    final side = run.puzzle.size.side;
    Finder key(int digit) => find.descendant(
      of: find.byType(PlayPad),
      matching: find.text('$digit'),
    );
    Future<void> tapCell(int cell) async {
      final box = tester.getRect(find.byType(PlayCells));
      final pitch = (box.shortestSide - 14) / side;
      final at =
          box.center +
          Offset(cell % side - side / 2 + .5, cell ~/ side - side / 2 + .5) *
              pitch;
      await tester.tapAt(at);
      await wait(200);
    }

    await shot('empty');
    final open = [
      for (var i = 0; i < run.puzzle.givens.length; i++)
        if (!run.isFixed(i)) i,
    ];
    await tapCell(open.last);
    await press(find.bySemanticsLabel(copy.sudokuPencil), 200);
    await press(key(1), 200);
    await press(key(3), 200);
    await press(find.bySemanticsLabel(copy.sudokuPencil), 200);
    for (final (i, cell) in open.indexed) {
      final digit = run.puzzle.solution[cell];
      await tapCell(cell);
      if (i == open.length ~/ 2) {
        await press(key(digit % side + 1), 200);
        await shot('wrong');
      }
      await press(key(digit), 200);
      if (i == open.length ~/ 3) await shot('play');
    }
    await wait(300);
    expect(frame.verdict, isTrue);
    await shot('right');
    await next();
    await shot('result');
  }

  Future<void> _water() async {
    final run = (await store.activeWater())!.replay();
    Finder tube(int index) => find.byKey(ValueKey('water-tube-$index'));
    await shot('play');
    for (final (i, move) in run.puzzle.solution.indexed) {
      await press(tube(move.from), 200);
      if (i == 1) {
        // Onto a tube that cannot take it, then the right one.
        final board = (await store.activeWater())!.replay().board;
        final full = [
          for (var to = 0; to < board.tubes.length; to++)
            if (to != move.from &&
                board.pourAmount((from: move.from, to: to)) == 0)
              to,
        ];
        await press(tube(full.first), 200);
        await shot('wrong');
      }
      if (i == run.puzzle.solution.length ~/ 2) await shot('answer');
      await press(tube(move.to), 600);
    }
    expect(frame.verdict, isTrue);
    await shot('right');
    await next();
    await shot('result');
  }

  /// Solves the first and every later board, and leaves the second unsolved.
  /// The last boards of a tier are given up as well, once every state was
  /// seen.
  Future<void> _machine() async {
    for (var round = 0; find.byType(PlayFrame).evaluate().isNotEmpty; round++) {
      final dynamic run = await _run();
      final before = run.round as int;
      if (round == 0) {
        await shot('play');
        final actions = solveMachine(run as Object);
        for (final (i, action) in actions.indexed) {
          await _act(run, action);
          if (i == actions.length ~/ 2) {
            await wait(200);
            await shot('answer');
          }
        }
        await wait(200);
      } else {
        await shot('play2');
        for (final action in spoilMachine(run as Object)) {
          await _act(run, action);
        }
      }
      if (find.byType(PlayFrame).evaluate().isNotEmpty &&
          frame.verdict == null) {
        await _act(run, switch (id) {
          'PRB17' => FlightPathRun.waitAction,
          'PRB18' => NumberLinkRun.checkAction,
          _ => '+',
        });
        for (var n = 0; n < 40 && frame.verdict == null; n++) {
          await _act(run, FlightPathRun.waitAction);
        }
      }
      await wait(300);
      if (round == 0 || id != 'PRB08') {
        expect(frame.verdict, round == 0, reason: '$id round $before');
      }
      await shot(frame.verdict! ? 'right' : 'wrong');
      await next();
    }
    await shot('result');
  }

  /// On the beat, but the second rhythm mostly missed.
  Future<void> _drumming() async {
    for (var round = 0; find.byType(PlayFrame).evaluate().isNotEmpty; round++) {
      final DrumBeatRun run = await _run() as DrumBeatRun;
      final pattern = run.pattern;
      await shot('play');
      await main(0);
      await tester.pump();
      var at = 0;
      for (final (i, note) in pattern.notes.indexed) {
        final due = (2 + note) * pattern.stepMs + (i == 1 ? 40 : 0);
        while (at < due) {
          final step = (due - at).clamp(1, 10);
          await tester.pump(Duration(milliseconds: step));
          at += step;
        }
        if (round == 1 && i > 0) continue;
        await tester.tap(find.byType(BeatPad));
        await tester.pump();
        if (i == 2) await shot('answer');
      }
      await wait(1500);
      expect(frame.verdict, round != 1, reason: '$id round $round');
      await shot(frame.verdict! ? 'right' : 'wrong');
      await next();
    }
    await shot('result');
  }

  /// One tower, dropped on the block below until it stands.
  Future<void> _stack() async {
    await shot('play');
    for (var n = 0; n < 40 && frame.verdict == null; n++) {
      final TowerStackRun run = await _run() as TowerStackRun;
      final dynamic tower = tester.state(
        find.byWidgetPredicate((widget) => '${widget.runtimeType}' == '_Tower'),
      );
      if (n == 4) await shot('answer');
      final aim = run.top.left + (n == 5 ? 3 : 0);
      for (var t = 0; t < 1500 && (tower.left as int) != aim; t++) {
        await tester.pump(const Duration(milliseconds: 8));
      }
      await tester.tapAt(tester.getCenter(find.byType(PlayScene)));
      await tester.pump(const Duration(milliseconds: 30));
      if (n == 5) {
        await tester.pump(const Duration(milliseconds: 150));
        await shot('cut');
      }
      await wait(500);
    }
    await shot(frame.verdict! ? 'right' : 'wrong');
    await next();
    await shot('result');
  }

  /// Solves every board but the second.
  Future<void> _scene() async {
    for (var round = 0; find.byType(PlayFrame).evaluate().isNotEmpty; round++) {
      final Object run = await _run() as Object;
      // Everyone gets across in the end; there is no other way out.
      final wrong = round == 1 && id != 'LOG16';
      await shot(wrong ? 'play2' : 'play');
      final actions = wrong ? spoilScene(run) : solveScene(run);
      for (final (i, action) in actions.indexed) {
        await _do(action);
        if (i == actions.length ~/ 2 && !wrong) {
          await wait(200);
          await shot('answer');
        }
      }
      await wait(300);
      expect(frame.verdict, !wrong, reason: '$id round $round');
      await shot(wrong ? 'wrong' : 'right');
      await next();
    }
    await shot('result');
  }

  Future<void> _do(String action) async {
    if (action == '!' && id.startsWith('LAN')) {
      return press(find.text(copy.wordGridFinish), 300);
    }
    final board = find.byType(LetterBoard);
    if (board.evaluate().isNotEmpty && action != '.') {
      final widget = tester.widget<LetterBoard>(board);
      final box = tester.getRect(
        find.descendant(of: board, matching: find.byType(RawGestureDetector)),
      );
      final i = action.codeUnitAt(0) - (id == 'LAN16' ? 65 : 48);
      final pitch = box.width / widget.side;
      await tester.tapAt(
        box.topLeft +
            Offset(i % widget.side + .5, i ~/ widget.side + .5) * pitch,
      );
      return wait(60);
    }
    final on = find.byKey(ValueKey('act-$action'));
    if (action.isEmpty) {
      await wait(900);
      await shot('moving');
      return wait(5000);
    }
    if (action == MazeNavigationRun.forfeitAction && id == 'SPA11') {
      return press(find.text(copy.mazeNavigationForfeit), 300);
    }
    if (action == '+' && (id == 'MUL04' || id == 'MUL10')) {
      return press(find.text(copy.sokobanGiveUp), 300);
    }
    if (on.evaluate().isEmpty && '+.!?~>d'.contains(action)) {
      return main(300);
    }
    await press(on, 80);
  }

  /// Taps what stands for [action] on the board of a machine.
  Future<void> _act(dynamic run, String action) async {
    Finder spot(int i) => find.byKey(ValueKey('spot-$i'));
    Finder cell(int i) => find
        .descendant(
          of: find.byType(PlayCells),
          matching: find.byWidgetPredicate(
            (widget) => widget is GestureDetector && widget.onTapDown != null,
          ),
        )
        .at(i);
    Future<void> linkCell(int i) async {
      final board = find.byType(LinkBoard);
      final n = tester.widget<LinkBoard>(board).size;
      final box = tester.getRect(
        find.descendant(of: board, matching: find.byType(PlayWell)),
      );
      final pitch = (box.width - 14) / n;
      await tester.tapAt(
        box.topLeft +
            const Offset(7, 7) +
            Offset(i % n + .5, i ~/ n + .5) * pitch,
      );
      await wait(60);
    }

    final code = action.codeUnitAt(0);
    Finder key(IconData icon) =>
        find.descendant(of: find.byType(PlayPad), matching: find.byIcon(icon));
    if (action == '+' || action == NumberLinkRun.checkAction) {
      final label = {
        'PRB05': copy.sokobanGiveUp,
        'PRB06': copy.sokobanGiveUp,
        'PRB11': copy.sokobanGiveUp,
        'PRB12': copy.sokobanGiveUp,
      }[id];
      return label == null ? main(300) : press(find.text(label), 300);
    }
    switch (run) {
      case HanoiRun():
        final move = int.parse(action);
        await press(spot(move ~/ 3), 80);
        await press(spot(move % 3), 260);
      case PipeConnectRun():
        await press(
          cell(code - PipeConnectRun.turnAction(0).codeUnitAt(0)),
          60,
        );
      case FlowNetworkRun():
        await linkCell(code - FlowNetworkRun.cellAction(0).codeUnitAt(0));
      case NumberLinkRun():
        await linkCell(code - NumberLinkRun.cellAction(0).codeUnitAt(0));
      case SokobanRun():
        await press(
          key(switch (Move.values.firstWhere((m) => m.code == action)) {
            Move.up => Icons.arrow_upward_rounded,
            Move.right => Icons.arrow_forward_rounded,
            Move.down => Icons.arrow_downward_rounded,
            Move.left => Icons.arrow_back_rounded,
          }),
          60,
        );
      case UnblockRun():
        final forward = action == UnblockRun.forwardAction;
        if (!forward && action != UnblockRun.backAction) {
          final i = code - UnblockRun.selectAction(0).codeUnitAt(0);
          return press(find.byKey(ValueKey('block-$i')), 60);
        }
        final UnblockRun now = await _run() as UnblockRun;
        final across = now.blocks[now.selected].across;
        await press(
          key(
            across
                ? (forward
                      ? Icons.arrow_forward_rounded
                      : Icons.arrow_back_rounded)
                : forward
                ? Icons.arrow_downward_rounded
                : Icons.arrow_upward_rounded,
          ),
          60,
        );
      case SlidingPuzzleRun():
        final SlidingPuzzleRun now = await _run() as SlidingPuzzleRun;
        final at = code - SlidingPuzzleRun.slideAction(0).codeUnitAt(0);
        await press(find.byKey(ValueKey('tile-${now.board[at]}')), 160);
      case ResourcePlannerRun():
        await press(
          find.descendant(
            of: find.byType(PlayGrid),
            matching: find.byKey(
              ValueKey(code - ResourcePlannerRun.doorAction(0).codeUnitAt(0)),
            ),
          ),
          60,
        );
      case RouteOptimizerRun():
        await press(
          spot(code - RouteOptimizerRun.placeAction(0).codeUnitAt(0)),
          60,
        );
      case BridgeBuilderRun():
        await press(
          spot(code - BridgeBuilderRun.linkAction(0).codeUnitAt(0)),
          60,
        );
      case CircuitPuzzleRun():
        final circuit = run.circuit;
        await press(
          spot(
            circuit.lamps.length +
                circuit.gates.length +
                code -
                CircuitPuzzleRun.switchAction(0).codeUnitAt(0),
          ),
          60,
        );
      case TrafficControlRun():
        await press(
          key(
            action == Phase.northSouth.code
                ? Icons.swap_vert_rounded
                : Icons.swap_horiz_rounded,
          ),
          60,
        );
      case GearPuzzleRun():
        if (action == GearPuzzleRun.idlerAction) {
          return press(find.text(copy.gearPuzzleIdler), 60);
        }
        // The driver is the first spot and cannot be changed.
        await press(
          spot(1 + code - GearPuzzleRun.slotAction(0).codeUnitAt(0)),
          60,
        );
      case ChainReactionRun():
        final board = run.board;
        final (r, c) =
            board.cells[code - ChainReactionRun.turnAction(0).codeUnitAt(0)];
        final at = r * board.size + c;
        final can = [
          for (final (i, (r, c)) in board.cells.indexed)
            if (board.turnable[i]) r * board.size + c,
        ]..sort();
        await press(cell(can.indexOf(at)), 60);
      case FlightPathRun():
        if (action == FlightPathRun.waitAction) return main(60);
        final k = code - 97;
        await press(find.byType(PlayPad).at(k), 60);
    }
  }

  Future<dynamic> _run() async {
    final dynamic actions = choiceScreen(tester).actions;
    final dynamic session = await actions.active() ?? await actions.latest();
    return session.replay();
  }

  /// Games on the shared screen: right, then wrong, then right to the end.
  Future<void> _rounds() async {
    for (var round = 0; find.byType(PlayFrame).evaluate().isNotEmpty; round++) {
      final dynamic run = await _run();
      final wrong = round == 1;
      await shot('play');
      switch (run) {
        case TruthLiesRun():
          for (var i = 0; i < run.puzzle.speakerCount; i++) {
            final honest = TruthPuzzle.isTruthful(run.puzzle.solution, i);
            await press(
              find.bySemanticsLabel(
                copy.truthLiesRoleFor(
                  String.fromCharCode(65 + i),
                  honest != (wrong && i == 1)
                      ? copy.truthLiesHonest
                      : copy.truthLiesLiar,
                ),
              ),
              200,
            );
          }
        case DeductionCardsRun():
          final out = [
            for (final (i, card) in run.available.indexed)
              if (!run.clue.accepts(run.puzzle.cards[card])) i,
          ];
          for (final i in wrong ? out.skip(1) : out) {
            await piece(i, 200);
          }
          if (wrong) {
            await piece(
              [
                for (var i = 0; i < run.available.length; i++) i,
              ].firstWhere((i) => !out.contains(i)),
              200,
            );
          }
        case NumberBalanceRun():
          final tiles = run.puzzle.tiles;
          final (:left, :right) = run.puzzle.solution;
          Future<void> put(int tile) => press(
            find.bySemanticsLabel(copy.numberBalanceTile(tiles[tile])),
            200,
          );
          if (wrong) {
            await put(right);
            await put(left);
          } else {
            await put(left);
            await put(right);
          }
        case LogicGatesRun():
          final gates = wrong
              ? <(LogicGateKind, int, int?)>[(LogicGateKind.and, 0, 1)]
              : solveGates(run.puzzle);
          final inputs = run.puzzle.tier.inputs;
          Finder signal(int at) => find.descendant(
            of: find.byType(PlayPad),
            matching: find.text(
              at < inputs
                  ? String.fromCharCode(65 + at)
                  : 'G${at - inputs + 1}',
            ),
          );
          for (final (i, (kind, a, b)) in gates.indexed) {
            await press(
              find.bySemanticsLabel(
                copy.logicGatesAdd(switch (kind) {
                  LogicGateKind.not => copy.booleanChallengeNot,
                  LogicGateKind.and => copy.booleanChallengeAnd,
                  LogicGateKind.or => copy.booleanChallengeOr,
                  LogicGateKind.xor => copy.booleanChallengeXor,
                }),
              ),
              200,
            );
            await press(signal(a), 200);
            if (b != null) {
              if (i == gates.length - 1) await shot('wiring');
              await press(signal(b), 200);
            }
          }
          await press(find.text(copy.logicGatesChooseOutput), 200);
          await press(signal(inputs + gates.length - 1), 200);
        case RuleDiscoveryRun():
          for (final (i, profile) in run.puzzle.profiles.indexed) {
            await press(
              find.bySemanticsLabel(
                copy.ruleDiscoveryClassifyItem(
                  i + 1,
                  run.puzzle.answer.fits(profile) != (wrong && i == 1)
                      ? copy.ruleDiscoveryFits
                      : copy.ruleDiscoveryDoesNotFit,
                ),
              ),
              200,
            );
          }
        case DetectiveLogicRun():
          final puzzle = run.puzzle;
          final text = caseTextIn(copy.localeName);
          for (final clue in puzzle.minimumProof) {
            await press(
              find.textContaining('${text(puzzle.evidence(clue).source)}: '),
              200,
            );
          }
          final who = wrong
              ? (puzzle.solution + 1) % puzzle.suspects.length
              : puzzle.solution;
          await press(
            find.bySemanticsLabel(
              RegExp(
                '^${RegExp.escape(copy.detectiveLogicDossier(puzzle.person(who)))} ',
              ),
            ),
            200,
          );
        case SetTheoryRun():
          final members = run.puzzle.members(run.puzzle.target);
          for (final i in wrong ? members.skip(1) : members) {
            await piece(i - 1, 200);
          }
          if (wrong) {
            await piece(
              [
                    for (var i = 1; i <= run.puzzle.elements; i++) i,
                  ].firstWhere((i) => !members.contains(i)) -
                  1,
              200,
            );
          }
      }
      await wait(200);
      await shot('answer');
      await main();
      expect(frame.verdict, !wrong);
      await shot(wrong ? 'wrong' : 'right');
      await next();
    }
    await shot('result');
  }
}

/// A circuit within the budget that gives the wanted table.
List<(LogicGateKind, int, int?)> solveGates(LogicCircuitPuzzle puzzle) {
  final all = (1 << puzzle.rowCount) - 1;
  List<(LogicGateKind, int, int?)>? search(List<int> signals, int left) {
    final last = signals.length - 1;
    if (last >= puzzle.tier.inputs && signals[last] == puzzle.targetMask) {
      return [];
    }
    if (left == 0) return null;
    for (final kind in puzzle.tier.palette) {
      for (var a = 0; a <= last; a++) {
        for (var b = a + 1; b <= (kind.arity == 1 ? a + 1 : last); b++) {
          final value =
              all &
              switch (kind) {
                LogicGateKind.not => ~signals[a],
                LogicGateKind.and => signals[a] & signals[b],
                LogicGateKind.or => signals[a] | signals[b],
                LogicGateKind.xor => signals[a] ^ signals[b],
              };
          if (signals.contains(value)) continue;
          final rest = search([...signals, value], left - 1);
          if (rest != null) {
            return [(kind, a, kind.arity == 1 ? null : b), ...rest];
          }
        }
      }
    }
    return null;
  }

  return search([
    for (var input = 0; input < puzzle.tier.inputs; input++)
      [
        for (var row = 0; row < puzzle.rowCount; row++)
          if (LogicCircuitPuzzle.input(row, input)) 1 << row,
      ].fold(0, (mask, bit) => mask | bit),
  ], puzzle.tier.budget)!;
}
