import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/problem_solving/lights_out_rules.dart';
import 'package:cognivia/games/problem_solving/lights_out_screen.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Independent oracle: the fewest presses by trying every press set (each
/// light needs pressing at most once), for boards up to 4 x 4.
int _bruteFewest(List<bool> lights, int n) {
  var best = 1 << 30;
  for (var mask = 0; mask < 1 << (n * n); mask++) {
    final board = [...lights];
    var count = 0;
    for (var cell = 0; cell < n * n; cell++) {
      if ((mask >> cell) & 1 == 0) continue;
      count++;
      final r = cell ~/ n, c = cell % n;
      for (final (dr, dc) in const [(0, 0), (1, 0), (-1, 0), (0, 1), (0, -1)]) {
        final nr = r + dr, nc = c + dc;
        if (nr >= 0 && nc >= 0 && nr < n && nc < n) {
          board[nr * n + nc] = !board[nr * n + nc];
        }
      }
    }
    if (count < best && board.every((on) => !on)) best = count;
  }
  return best;
}

void main() {
  test('boards are solvable and the fewest presses are right', () {
    for (final tier in LightsOutTier.values) {
      for (
        var seed = 1;
        seed <= (tier == LightsOutTier.standard ? 40 : 300);
        seed++
      ) {
        for (final b in LightsOutDeck(seed: seed, tier: tier).boards) {
          final presses = fewestPresses(b.lights, b.size)!;
          var board = [...b.lights];
          for (final p in presses) {
            board = pressLight(board, b.size, p);
          }
          expect(board.every((on) => !on), isTrue);
          expect(presses.length, b.fewest);
          if (b.size <= 4) {
            expect(
              _bruteFewest(b.lights, b.size),
              b.fewest,
              reason: '$tier $seed',
            );
          }
        }
      }
    }
  });

  test('scoring rewards the fewest presses; undo gives a press back', () {
    final run = LightsOutRun(
      LightsOutDeck(seed: 3, tier: LightsOutTier.starter),
    );
    final first = fewestPresses(run.board.lights, run.board.size)!;
    run.apply(LightsOutRun.pressAction(0));
    expect(run.apply(LightsOutRun.undoAction), isTrue);
    expect(run.used, 0);
    for (final p in first) {
      run.apply(LightsOutRun.pressAction(p));
    }
    expect(run.correct, isTrue);
    for (var r = 1; r < run.roundCount; r++) {
      run.apply(LightsOutRun.advanceAction);
      for (var i = 0; i < run.board.limit; i++) {
        if (run.reviewing) break;
        run.apply(LightsOutRun.pressAction(i.isEven ? 0 : 1));
      }
    }
    expect(run.complete, isTrue);
    expect(run.points, lessThan(100));
    expect(run.points, greaterThanOrEqualTo(33));
  });

  test('snapshots restore and history scores', () async {
    final source = MemorySqlStore(NativeDatabase.memory());
    final target = MemorySqlStore(NativeDatabase.memory());
    addTearDown(source.close);
    addTearDown(target.close);
    var active = await source.startLightsOut(
      seed: 7,
      tier: LightsOutTier.starter,
    );
    active = await source.saveLightsOut(
      active,
      LightsOutRun.pressAction(4),
      activeMs: 20,
    );
    final checkpoint = active;
    final backup = ProgressBackup.decode(
      (await source.exportProgress()).encode(),
    );
    expect(backup.version, 18);
    expect(backup.coversAllGames, isTrue);
    await target.restoreProgress(backup, RestoreMode.merge);
    active = (await target.activeLightsOut())!;
    expect(active.toRow(), checkpoint.toRow());
    active = await target.saveLightsOut(
      active,
      LightsOutRun.undoAction,
      activeMs: 25,
    );
    while (active.completedMs == null) {
      final run = active.replay();
      if (run.reviewing) {
        active = await target.saveLightsOut(
          active,
          LightsOutRun.advanceAction,
          activeMs: active.activeMs,
        );
        continue;
      }
      for (final p in fewestPresses(run.lights, run.board.size)!) {
        active = await target.saveLightsOut(
          active,
          LightsOutRun.pressAction(p),
          activeMs: active.activeMs + 2,
        );
      }
    }
    final entries = (await target.completedHistory(
      game: GameDefinition.lightsOut,
    )).entries;
    expect(entries.single.score, 100);
  });

  testWidgets('Vietnamese practice at 200% and 320 px turns the lights off', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final store = MemorySqlStore(NativeDatabase.memory());
    addTearDown(store.close);
    await tester.binding.setSurfaceSize(const Size(320, 1600));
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
        home: LightsOutScreen(initialSeed: 61, store: store),
      ),
    );
    await tester.pumpAndSettle();
    final start = find.text(copy.tutorial);
    await tester.ensureVisible(start);
    await tester.tap(start);
    await tester.pumpAndSettle();
    final centre = find.bySemanticsLabel(
      copy.gridCellLabel(2, 2, copy.lightsOutOn),
    );
    await tester.ensureVisible(centre);
    await tester.tap(centre);
    await tester.pumpAndSettle();
    expect(find.text(copy.lightsOutSolved(1, 1)), findsOneWidget);
    expect(tester.takeException(), isNull);
    semantics.dispose();
  });
}
