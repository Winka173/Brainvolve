import 'package:cognivia/games/framework/cue_recall_run.dart';
import 'package:cognivia/games/framework/play/play.dart';
import 'package:cognivia/games/memory/number_recall_rules.dart';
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
];

/// Games that show for a set time and then ask by themselves.
const cueGames = [
  'MEM05', 'MEM06', 'MEM08', 'MEM09', 'MEM11', 'MEM12', 'MEM13', 'MEM19', //
];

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
    default:
      fail('no driver');
  }
}
