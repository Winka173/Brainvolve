import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/framework/play/play.dart';
import 'package:cognivia/games/logic/grid_puzzle.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Actions that turn the current grid into the solution.
List<String> solveActions(GridPuzzleRun run) {
  final p = run.puzzle;
  final out = <String>[];
  for (var i = 0; i < p.rows * p.cols; i++) {
    if (run.isGiven(i) || run.puzzle.accepts(i, run.cells[i])) continue;
    final want = List.generate(
      p.states,
      (v) => v,
    ).firstWhere((v) => p.accepts(i, v));
    if (run.input == GridInput.cycle) {
      final taps = (want - run.cells[i]) % p.states;
      for (var t = 0; t < taps; t++) {
        out.add(GridPuzzleRun.cellAction(i));
      }
    } else {
      out
        ..add(GridPuzzleRun.cellAction(i))
        ..add(GridPuzzleRun.valueAction(want));
    }
  }
  return out;
}

/// A typed view of one game's store methods.
typedef GridStoreHooks<S> = ({
  Future<S> Function(MemorySqlStore store) start,
  Future<S> Function(MemorySqlStore store, S session, String action, int ms)
  save,
  Future<S?> Function(MemorySqlStore store) active,
  GridPuzzleRun Function(S session) replay,
  Map<String, Object?> Function(S session) row,
  int? Function(S session) completed,
});

/// Backup round trip mid-puzzle, then a full solve scored 100 in history.
Future<void> checkGridStorage<S>(
  GridStoreHooks<S> hooks,
  GameDefinition game,
) async {
  final source = MemorySqlStore(NativeDatabase.memory());
  final target = MemorySqlStore(NativeDatabase.memory());
  addTearDown(source.close);
  addTearDown(target.close);
  var active = await hooks.start(source);
  final first = solveActions(hooks.replay(active)).first;
  active = await hooks.save(source, active, first, 20);
  final checkpoint = active;
  final backup = ProgressBackup.decode(
    (await source.exportProgress()).encode(),
  );
  expect(backup.version, 18);
  expect(backup.coversAllGames, isTrue);
  await target.restoreProgress(backup, RestoreMode.merge);
  active = (await hooks.active(target)) as S;
  expect(hooks.row(active), hooks.row(checkpoint));
  var ms = 30;
  while (hooks.completed(active) == null) {
    final run = hooks.replay(active);
    if (run.reviewing) {
      active = await hooks.save(
        target,
        active,
        GridPuzzleRun.advanceAction,
        ms,
      );
      continue;
    }
    for (final a in solveActions(run)) {
      active = await hooks.save(target, active, a, ms += 2);
    }
    active = await hooks.save(target, active, GridPuzzleRun.checkAction, ms);
  }
  final entries = (await target.completedHistory(game: game)).entries;
  expect(entries.single.score, 100);
}

/// Opens practice in Vietnamese at 200% and 320 px in the dark theme,
/// solves it through the cells' semantics labels and the value keys.
Future<void> checkGridPractice(
  WidgetTester tester,
  Widget screen,
  GridPuzzleRun practice,
  String Function(AppLocalizations copy, int cell, int value) label, {
  String Function(int value)? valueKey,
}) async {
  final semantics = tester.ensureSemantics();
  await tester.binding.setSurfaceSize(const Size(320, 2200));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  tester.platformDispatcher.textScaleFactorTestValue = 2;
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
  const locale = Locale('vi');
  final copy = lookupAppLocalizations(locale);
  await tester.pumpWidget(
    MaterialApp(
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: ThemeData.dark(),
      home: screen,
    ),
  );
  await tester.pumpAndSettle();
  Future<void> tap(Finder f) async {
    await tester.ensureVisible(f.first);
    await tester.tap(f.first);
    await tester.pumpAndSettle();
  }

  await tap(find.text(copy.tutorial));
  for (final action in solveActions(practice)) {
    final code = action.codeUnitAt(0);
    if (code < 112) {
      final cell = code - 48;
      await tap(find.bySemanticsLabel(label(copy, cell, practice.cells[cell])));
    } else {
      await tap(
        find.descendant(
          of: find.byType(PlayPad),
          matching: find.text(valueKey!(code - 112)),
        ),
      );
    }
    practice.apply(action);
  }
  await tap(find.text(copy.gridCheck));
  expect(find.text(copy.gridSolved), findsOneWidget);
  expect(tester.takeException(), isNull);
  semantics.dispose();
}

/// An in-memory store closed when the test ends.
MemorySqlStore memoryStore() {
  final store = MemorySqlStore(NativeDatabase.memory());
  addTearDown(store.close);
  return store;
}
