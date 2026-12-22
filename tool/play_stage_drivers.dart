import 'package:cognivia/games/framework/play/play.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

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
}
