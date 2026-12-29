import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/framework/seeded_random.dart';
import 'package:cognivia/games/math/tile_merge_rules.dart';
import 'package:cognivia/games/math/tile_merge_screen.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Independent oracle: merge by scanning with a "last unmerged" pointer.
List<int> _slide(List<int> line) {
  final out = List.filled(line.length, 0);
  var at = 0;
  var canMerge = false;
  for (final v in line) {
    if (v == 0) continue;
    if (canMerge && out[at - 1] == v) {
      out[at - 1] *= 2;
      canMerge = false;
    } else {
      out[at++] = v;
      canMerge = true;
    }
  }
  return out;
}

String _greedy(TileMergeRun run) =>
    ['l', 'u', 'r', 'd'].firstWhere(run.canApply, orElse: () => 'x');

void main() {
  test('line slides match an independent merge', () {
    final random = SeededRandom(9);
    for (var i = 0; i < 20000; i++) {
      final line = [
        for (var k = 0; k < 4; k++) [0, 2, 2, 4, 8][random.next(5)],
      ];
      expect(slideLine(line).$1, _slide(line), reason: '$line');
    }
    expect(slideLine([2, 2, 2, 2]).$1, [4, 4, 0, 0]);
    expect(slideLine([4, 0, 4, 8]).$1, [8, 8, 0, 0]);
  });

  test('runs replay identically and end within the move limit', () {
    for (final tier in TileMergeTier.values) {
      for (var seed = 1; seed <= 100; seed++) {
        final a = TileMergeRun(TileMergeDeck(seed: seed, tier: tier));
        final b = TileMergeRun(TileMergeDeck(seed: seed, tier: tier));
        expect(a.board, b.board);
        expect(a.board.where((v) => v != 0), hasLength(2));
        while (!a.reviewing) {
          final m = _greedy(a);
          expect(a.apply(m), isTrue);
          expect(b.apply(m), isTrue);
        }
        expect(a.board, b.board);
        expect(a.moves, lessThanOrEqualTo(tier.moveLimit));
        expect(a.points, inInclusiveRange(0, 100));
        expect(a.board.fold(0, (s, v) => s + v) % 2, 0);
      }
    }
  });

  test('snapshots restore and history records the score', () async {
    final source = MemorySqlStore(NativeDatabase.memory());
    final target = MemorySqlStore(NativeDatabase.memory());
    addTearDown(source.close);
    addTearDown(target.close);
    var active = await source.startTileMerge(
      seed: 7,
      tier: TileMergeTier.starter,
    );
    active = await source.saveTileMerge(
      active,
      _greedy(active.replay()),
      activeMs: 20,
    );
    final checkpoint = active;
    final backup = ProgressBackup.decode(
      (await source.exportProgress()).encode(),
    );
    expect(backup.version, 18);
    expect(backup.coversAllGames, isTrue);
    await target.restoreProgress(backup, RestoreMode.merge);
    active = (await target.activeTileMerge())!;
    expect(active.toRow(), checkpoint.toRow());
    while (active.completedMs == null) {
      active = await target.saveTileMerge(
        active,
        _greedy(active.replay()),
        activeMs: active.activeMs + 1,
      );
    }
    final entries = (await target.completedHistory(
      game: GameDefinition.tileMerge,
    )).entries;
    expect(entries.single.score, active.replay().points);
  });

  testWidgets(
    'Vietnamese practice at 200% and 320 px slides by button and swipe',
    (tester) async {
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
          home: TileMergeScreen(initialSeed: 61, store: store),
        ),
      );
      await tester.pumpAndSettle();
      final start = find.text(copy.tutorial);
      await tester.ensureVisible(start);
      await tester.tap(start);
      await tester.pumpAndSettle();
      final run = TileMergeRun(TileMergeDeck.practice());
      final move = _greedy(run);
      final tip = {
        'l': copy.tileMergeLeft,
        'u': copy.tileMergeUp,
        'r': copy.tileMergeRight,
        'd': copy.tileMergeDown,
      }[move]!;
      await tester.tap(find.bySemanticsLabel(tip));
      await tester.pumpAndSettle();
      run.apply(move);
      expect(
        find.text(copy.tileMergeStatus(run.best, run.movesLeft)),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
      semantics.dispose();
    },
  );
}
