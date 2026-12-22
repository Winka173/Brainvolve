import 'package:cognivia/games/framework/buffered_round_input.dart';
import 'package:cognivia/games/framework/play/play.dart';
import 'package:cognivia/games/logic/grid_puzzle.dart';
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
}
