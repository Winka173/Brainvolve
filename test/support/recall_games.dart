import 'package:cognivia/games/attention/ignore_noise_rules.dart';
import 'package:cognivia/games/attention/ignore_noise_screen.dart';
import 'package:cognivia/games/attention/peripheral_focus_rules.dart';
import 'package:cognivia/games/attention/peripheral_focus_screen.dart';
import 'package:cognivia/games/attention/selective_attention_rules.dart';
import 'package:cognivia/games/attention/selective_attention_screen.dart';
import 'package:cognivia/games/attention/signal_watch_rules.dart';
import 'package:cognivia/games/attention/signal_watch_screen.dart';
import 'package:cognivia/games/framework/cue_recall_run.dart';
import 'package:cognivia/games/framework/play/play.dart';
import 'package:cognivia/games/memory/n_back_rules.dart';
import 'package:cognivia/games/memory/n_back_screen.dart';
import 'package:cognivia/games/memory/no_repeat_rules.dart';
import 'package:cognivia/games/memory/no_repeat_screen.dart';
import 'package:cognivia/games/memory/number_recall_rules.dart';
import 'package:cognivia/games/memory/pinball_recall_rules.dart';
import 'package:cognivia/games/memory/pinball_recall_screen.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:cognivia/games/memory/symbol_recall_rules.dart';
import 'package:cognivia/games/memory/dual_memory_rules.dart';
import 'package:cognivia/games/memory/face_name_rules.dart';
import 'package:cognivia/games/memory/flash_memory_rules.dart';
import 'package:cognivia/games/memory/memory_matrix_rules.dart';
import 'package:cognivia/games/memory/memory_path_rules.dart';
import 'package:cognivia/games/memory/hidden_objects_rules.dart';
import 'package:cognivia/games/memory/location_recall_rules.dart';
import 'package:cognivia/games/memory/object_recall_rules.dart';
import 'package:cognivia/games/memory/story_recall_rules.dart';
import 'package:cognivia/games/memory/visual_snapshot_rules.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'play_games.dart';

/// Games that show something, hide it and ask for it.
const recallGames = [
  'MEM04', 'MEM07', 'MEM10', 'MEM14', 'MEM16', 'MEM17', 'MEM18', //
  ...cueGames,
  ...liveGames,
  ...showGames,
];

/// Games that show for a set time and then ask by themselves.
const cueGames = [
  'MEM05', 'MEM06', 'MEM08', 'MEM09', 'MEM11', 'MEM12', 'MEM13', 'MEM19', //
];

/// Games that take answers from the first frame.
const liveGames = ['MEM20', 'MEM21', 'MEM22'];

/// Games that show their item when the player asks for it.
const showGames = ['ATT09', 'ATT10', 'ATT11', 'ATT13'];

/// Presses [button] and looks again before a hidden interval is over; the
/// pieces take a second to settle.
Future<void> pressOnly(WidgetTester tester, Finder button) async {
  await tester.ensureVisible(button);
  await tester.tap(button);
  await settle(tester, 300);
}

/// Presses the board's own button.
Future<void> pressMain(WidgetTester tester) async {
  final button = find.descendant(
    of: find.byType(PlayFrame),
    matching: find.byType(FilledButton),
  );
  await tester.ensureVisible(button.last);
  await tester.tap(button.last);
  await settle(tester, 700);
}

/// Taps the piece at [index] of a [RecallGrid].
Future<void> tapRecall(WidgetTester tester, int index) async {
  final piece = find.byKey(ValueKey('recall-$index'));
  await tester.ensureVisible(piece);
  await tester.pump();
  await tester.tap(piece);
  await settle(tester, 300);
}

/// Hides what is being studied and waits until answers are taken.
Future<void> toRecall(WidgetTester tester) async {
  if ([
    NBackScreen,
    PinballRecallScreen,
    NoRepeatScreen,
  ].any((type) => find.byType(type).evaluate().isNotEmpty)) {
    return;
  }
  if ([
    IgnoreNoiseScreen,
    SelectiveAttentionScreen,
    SignalWatchScreen,
    PeripheralFocusScreen,
  ].any((type) => find.byType(type).evaluate().isNotEmpty)) {
    await pressMain(tester);
    if (find.byType(PeripheralFocusScreen).evaluate().isNotEmpty) {
      await pressMain(tester);
    }
    return;
  }
  final asks = tester.widget<PlayFrame>(find.byType(PlayFrame)).ask.title;
  bool waits() => find.byType(PlayExposure).evaluate().isNotEmpty;
  if (waits() || find.byType(SequenceStage).evaluate().isNotEmpty) {
    for (
      var t = 0;
      t < 300 &&
          tester.widget<PlayFrame>(find.byType(PlayFrame)).ask.title == asks;
      t++
    ) {
      await settle(tester, 100);
    }
    await settle(tester, 400);
    return;
  }
  await pressMain(tester);
  await settle(tester, 6000);
  await pressMain(tester);
}

/// Taps answer [index] of a [PlayStream].
Future<void> tapStream(WidgetTester tester, int index) async {
  final piece = find.descendant(
    of: find.byType(PlayStream),
    matching: find.byKey(ValueKey(index)),
  );
  await tester.ensureVisible(piece);
  await tester.pump();
  await tester.tap(piece);
  await settle(tester, 300);
}

/// Answers the whole board; [midway] runs while part of it is answered.
Future<void> recall(
  WidgetTester tester, {
  required bool right,
  Future<void> Function()? midway,
}) async {
  final off = right ? 0 : 1;
  switch (await savedRun(tester)) {
    case ObjectRecallRun(:final puzzle):
      final targets = [
        for (final (i, object) in puzzle.options.indexed)
          if (puzzle.contains(object)) i,
      ];
      final others = [
        for (var i = 0; i < puzzle.options.length; i++)
          if (!targets.contains(i)) i,
      ];
      for (final index in [...targets.skip(off), if (!right) others.first]) {
        await tapRecall(tester, index);
      }
      await midway?.call();
      await pressMain(tester);
    case HiddenObjectsRun(:final puzzle):
      final cells = [for (final item in puzzle.query) item.cell];
      if (!right) {
        cells.last = [
          for (var i = 0; i < puzzle.side * puzzle.side; i++) i,
        ].firstWhere((cell) => puzzle.study.every((p) => p.cell != cell));
      }
      for (final (i, cell) in cells.indexed) {
        if (i == cells.length - 1) await midway?.call();
        await tapRecall(tester, cell);
      }
      await pressMain(tester);
    case StoryRecallRun(:final story):
      for (final (i, question) in story.questions.indexed) {
        if (i == 0) await midway?.call();
        await tapPiece(
          tester,
          i == 0
              ? (question.answer + off) % question.options.length
              : question.answer,
        );
      }
    case FaceNameRun(:final puzzle):
      final names = [for (final item in puzzle.query) item.name];
      if (!right) {
        names.last = puzzle.options.firstWhere((name) => !names.contains(name));
      }
      for (final (i, name) in names.indexed) {
        if (i == 1) await midway?.call();
        await tapRecall(tester, puzzle.options.indexOf(name));
      }
      await pressMain(tester);
    case DualMemoryRun(:final board):
      for (final (i, probe) in board.probes.indexed) {
        if (i == 0) await midway?.call();
        final answer = probe.options.indexOf(board.bindings[probe.tag]);
        await tapRecall(
          tester,
          i == 0 ? (answer + off) % probe.options.length : answer,
        );
      }
    case LocationRecallRun(:final map):
      final places = [for (final item in map.placements) item.anchor];
      if (!right) {
        places.last = map.anchors.firstWhere((a) => !places.contains(a));
      }
      for (final (i, anchor) in places.indexed) {
        if (i == places.length - 1) await midway?.call();
        await tester.ensureVisible(find.byKey(ValueKey(anchor)));
        await tester.tap(find.byKey(ValueKey(anchor)));
        await settle(tester, 300);
      }
      await pressMain(tester);
    case VisualSnapshotRun(:final scene, :final tray):
      for (final (i, object) in tray.indexed) {
        await tester.tap(find.byType(PlayPiece).at(i));
        await settle(tester, 200);
        final target = scene.targets[object]!;
        await tapRecall(tester, target.cell);
        if (i == tray.length - 1) await midway?.call();
        final by = right || i > 0 ? target.turns : target.turns + 2;
        for (var t = 0; t < by % 4; t += scene.rotationStep) {
          await tester.tap(find.byType(PlayTool).last);
          await settle(tester, 200);
        }
      }
      await pressMain(tester);
    case NumberRecallRun(:final digits):
      final typed = right
          ? digits
          : '${digits.substring(0, digits.length - 1)}'
                '${(int.parse(digits[digits.length - 1]) + 1) % 10}';
      for (final (i, digit) in typed.split('').indexed) {
        if (i == 2) await midway?.call();
        final key = find.descendant(
          of: find.byType(PlayPad),
          matching: find.text(digit),
        );
        await tester.ensureVisible(key);
        await tester.tap(key);
        await settle(tester, 100);
      }
      await pressMain(tester);
    case SymbolRecallRun(:final puzzle):
      for (final (i, glyph) in puzzle.tray.indexed) {
        if (i == 1) await midway?.call();
        final seen = puzzle.target.contains(glyph);
        await tapRecall(tester, seen == (right || i > 0) ? 0 : 1);
      }
      await pressMain(tester);
    case CueRecallRun(:final puzzle, :final expectedOrder):
      for (final (i, cue) in expectedOrder.indexed) {
        if (i == 2) await midway?.call();
        final at = puzzle.pad.indexOf(cue);
        await tapRecall(
          tester,
          i == 0 && !right ? (at + 1) % puzzle.pad.length : at,
        );
      }
      await pressMain(tester);
    case MemoryPathRun(:final puzzle):
      final route = [...puzzle.route.skip(1)];
      if (!right) {
        // Another way for the first step that has one.
        await tapRecall(tester, route.first);
        await midway?.call();
        for (var t = 1; t < route.length; t++) {
          final dynamic now = await savedRun(tester);
          final open = [
            for (var c = 0; c < puzzle.side * puzzle.side; c++)
              if (now.canApply(c.toRadixString(36)) as bool) c,
          ];
          final other = open.where((c) => !route.contains(c));
          await tapRecall(
            tester,
            other.isNotEmpty
                ? other.first
                : open.contains(route[t])
                ? route[t]
                : open.first,
          );
        }
      } else {
        for (final (i, cell) in route.indexed) {
          if (i == 2) await midway?.call();
          await tapRecall(tester, cell);
        }
      }
      await pressMain(tester);
    case FlashMemoryRun(:final puzzle):
      await midway?.call();
      await tapPiece(
        tester,
        (puzzle.answerIndex + off) % puzzle.options.length,
      );
    case MemoryMatrixRun(:final board):
      final cells = [...board.tiles.keys];
      if (!right) {
        cells.last = [
          for (var i = 0; i < board.side * board.side; i++) i,
        ].firstWhere((cell) => !board.tiles.containsKey(cell));
      }
      for (final cell in cells) {
        await tapRecall(tester, cell);
      }
      await pressMain(tester);
      for (final shapes in const [true, false]) {
        for (var i = 0; i < board.attributes; i++) {
          final key = find.descendant(
            of: find.byType(PlayPad),
            matching: find.byType(PlayPiece),
          );
          await tester.ensureVisible(key.at(i));
          await tester.tap(key.at(i));
          await settle(tester, 200);
          for (final cell in cells) {
            final tile = board.tiles[cell];
            final value = tile == null
                ? 0
                : (shapes ? tile.shape.index : tile.texture.index);
            if (value == i) await tapRecall(tester, cell);
          }
          if (i == 1 && shapes) await midway?.call();
        }
        await pressMain(tester);
      }
    case NBackRun(:final deck):
      for (var i = 0; i < deck.cues.length; i++) {
        if (i == deck.n) await midway?.call();
        for (final channel in deck.channels) {
          if (i < deck.n || !right && i == deck.n) continue;
          final match = deck.matches(i, channel);
          final keys = find.descendant(
            of: find
                .byType(PlayPad)
                .at(deck.channels.toList().indexOf(channel)),
            matching: find.byType(PlayPiece),
          );
          await tester.ensureVisible(keys.at(match ? 0 : 1));
          await tester.tap(keys.at(match ? 0 : 1));
          await settle(tester, 100);
        }
        for (var t = 0; t < 100 && _cueOf(await savedRun(tester)) == i; t++) {
          await settle(tester, 100);
        }
        await settle(tester, 100);
      }
    case PinballRecallRun(:final puzzle):
      await settle(tester, 3200);
      await midway?.call();
      await tapPiece(
        tester,
        (puzzle.answerIndex + off) % puzzle.options.length,
      );
    case NoRepeatRun run:
      if (!right && run.round == 0) {
        await tapRecall(tester, 0);
        for (var t = 0; t < 40; t++) {
          run = (await savedRun(tester))! as NoRepeatRun;
          if (run.round > 0) break;
          await settle(tester, 100);
          if (t == 30) await tapText(tester, _next(tester));
        }
        await settle(tester, 700);
      }
      await midway?.call();
      await tapRecall(
        tester,
        run.layout.indexWhere((item) => run.opened.contains(item) != right),
      );
    case IgnoreNoiseRun(:final cue):
      await midway?.call();
      final sides = cue.tier.directions.toList();
      await tapStream(tester, (sides.indexOf(cue.target) + off) % sides.length);
    case SelectiveAttentionRun(:final valid):
      await midway?.call();
      await tapStream(tester, valid == right ? 0 : 1);
    case SignalWatchRun(:final stream):
      var missed = right;
      for (final (i, cue) in stream.indexed) {
        if (i == 1) await midway?.call();
        if (cue.mark == SignalMark.doubleBeacon) {
          if (missed) await tapStream(tester, 0);
          missed = true;
        }
        await tapStream(tester, 1);
      }
    case PeripheralFocusRun(:final panel):
      final zones = [...panel.signalZones];
      if (!right) {
        zones.last = panel.tier.zones.firstWhere(
          (zone) => !panel.signalZones.contains(zone),
        );
      }
      for (final (i, zone) in zones.indexed) {
        await tapRecall(tester, zone);
        if (i == 0) await midway?.call();
      }
      await pressMain(tester);
    default:
      fail('no driver');
  }
}

String _next(WidgetTester tester) => AppLocalizations.of(
  tester.element(find.byType(PlayFrame)),
).sequenceNextRound;

int? _cueOf(Object? run) => run is NBackRun ? run.index : null;
