import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/problem_solving/number_link_rules.dart';
import 'package:cognivia/games/problem_solving/number_link_screen.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

List<String> _solve(NumberLinkRun run) => [
  for (final path in run.puzzle.solution)
    for (final c in path) NumberLinkRun.cellAction(c),
];

void main() {
  test('stored layouts fill the board with paths of three or more cells', () {
    for (final tier in NumberLinkTier.values) {
      for (var seed = 1; seed <= 1000; seed++) {
        for (final p in NumberLinkDeck(seed: seed, tier: tier).puzzles) {
          final cells = [for (final path in p.solution) ...path]..sort();
          expect(cells, List.generate(p.size * p.size, (i) => i));
          expect(p.solution, hasLength(tier.pairs));
          for (final path in p.solution) {
            expect(path.length, greaterThanOrEqualTo(3));
            for (var i = 1; i < path.length; i++) {
              final a = path[i - 1], b = path[i];
              final dr = (a ~/ p.size - b ~/ p.size).abs(),
                  dc = (a % p.size - b % p.size).abs();
              expect(dr + dc, 1);
            }
          }
        }
      }
    }
  });

  test('drawing the stored layout solves; broken paths are partial', () {
    final run = NumberLinkRun(
      NumberLinkDeck(seed: 3, tier: NumberLinkTier.standard),
    );
    for (final a in _solve(run)) {
      expect(run.apply(a), isTrue, reason: a);
    }
    expect(run.filled, isTrue);
    run.apply(NumberLinkRun.checkAction);
    expect(run.correct, isTrue);
    run.apply(NumberLinkRun.advanceAction);
    final first = run.puzzle.solution.first;
    for (final c in first) {
      run.apply(NumberLinkRun.cellAction(c));
    }
    expect(run.linked(1), isTrue);
    // Cutting back to the start unlinks; undo removes cells.
    run.apply(NumberLinkRun.cellAction(first[1]));
    expect(run.linked(1), isFalse);
    expect(run.apply(NumberLinkRun.undoAction), isTrue);
    run.apply(NumberLinkRun.checkAction);
    expect(run.correct, isFalse);
    expect(run.points, 50);
  });

  test('snapshots restore and history scores', () async {
    final source = MemorySqlStore(NativeDatabase.memory());
    final target = MemorySqlStore(NativeDatabase.memory());
    addTearDown(source.close);
    addTearDown(target.close);
    var s = await source.startNumberLink(seed: 4, tier: NumberLinkTier.starter);
    s = await source.saveNumberLink(s, _solve(s.replay()).first, activeMs: 10);
    final backup = ProgressBackup.decode(
      (await source.exportProgress()).encode(),
    );
    expect(backup.version, 18);
    expect(backup.coversAllGames, isTrue);
    await target.restoreProgress(backup, RestoreMode.merge);
    final restored = (await target.activeNumberLink())!;
    expect(restored.toRow(), s.toRow());
    s = restored;
    while (s.completedMs == null) {
      final run = s.replay();
      if (run.reviewing) {
        s = await target.saveNumberLink(
          s,
          NumberLinkRun.advanceAction,
          activeMs: s.activeMs,
        );
        continue;
      }
      for (final a in _solve(run)) {
        s = await target.saveNumberLink(s, a, activeMs: s.activeMs + 1);
      }
      s = await target.saveNumberLink(
        s,
        NumberLinkRun.checkAction,
        activeMs: s.activeMs + 1,
      );
    }
    expect(
      (await target.completedHistory(
        game: GameDefinition.numberLink,
      )).entries.single.score,
      100,
    );
  });

  testWidgets('Vietnamese practice at 200% draws paths by dragging', (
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
        home: NumberLinkScreen(initialSeed: 61, store: store),
      ),
    );
    await tester.pumpAndSettle();
    final start = find.text(copy.tutorial);
    await tester.ensureVisible(start);
    await tester.tap(start);
    await tester.pumpAndSettle();
    final p = NumberLinkDeck.practice().puzzles.single;
    final run = NumberLinkRun(NumberLinkDeck.practice());
    for (final path in p.solution) {
      Finder cell(int c) => find.bySemanticsLabel(
        copy.gridCellLabel(
          c ~/ 4 + 1,
          c % 4 + 1,
          p.endAt(c) != 0
              ? copy.numberLinkEnd(p.endAt(c))
              : run.ownerOf(c) != 0
              ? copy.numberLinkPath(run.ownerOf(c))
              : copy.gridEmpty,
        ),
      );
      await tester.ensureVisible(cell(path.first));
      final gesture = await tester.startGesture(
        tester.getCenter(cell(path.first)),
      );
      run.apply(NumberLinkRun.cellAction(path.first));
      await tester.pump();
      for (final c in path.skip(1)) {
        await gesture.moveTo(tester.getCenter(cell(c)));
        run.apply(NumberLinkRun.cellAction(c));
        await tester.pump();
      }
      await gesture.up();
      await tester.pumpAndSettle();
    }
    final check = find.text(copy.gridCheck);
    await tester.ensureVisible(check);
    await tester.tap(check);
    await tester.pumpAndSettle();
    expect(find.text(copy.gridSolved), findsOneWidget);
    expect(tester.takeException(), isNull);
    semantics.dispose();
  });
}
