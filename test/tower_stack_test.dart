import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/spatial/tower_stack_rules.dart';
import 'package:cognivia/games/spatial/tower_stack_screen.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('drops trim to the overlap; snapping keeps the width', () {
    final run = TowerStackRun(
      TowerStackDeck(seed: 3, tier: TowerStackTier.starter),
    );
    final base = run.top;
    run.apply(TowerStackRun.dropAction(base.left + 1));
    expect(run.top.width, base.width);
    expect(run.perfectDrops, 1);
    run.apply(TowerStackRun.dropAction(base.left + 5));
    expect(run.top, (left: base.left + 5, width: base.width - 5));
    run.apply(TowerStackRun.dropAction(base.left));
    expect(run.top, (left: base.left + 5, width: base.width - 10));
    expect(run.height, 3);
    // Entirely off the tower ends the run.
    run.apply(TowerStackRun.dropAction(0));
    expect(run.missed, isTrue);
    expect(run.reviewing, isTrue);
    expect(run.points, (100 * 3 / 8).round());
  });

  test('independent overlap check over random drops', () {
    for (var seed = 1; seed <= 300; seed++) {
      final run = TowerStackRun(
        TowerStackDeck(seed: seed, tier: TowerStackTier.advanced),
      );
      var left = run.top.left, width = run.top.width, x = seed;
      while (!run.reviewing) {
        x = (x * 37 + 11) % (TowerStackDeck.width - width + 1);
        final drop = (x - left).abs() <= 1 ? left : x;
        final a = drop > left ? drop : left;
        final b = drop + width < left + width ? drop + width : left + width;
        run.apply(TowerStackRun.dropAction(x));
        if (b <= a) {
          expect(run.missed, isTrue);
        } else {
          expect(run.top, (left: a, width: b - a));
          left = a;
          width = b - a;
        }
      }
    }
  });

  test('snapshots restore and history scores', () async {
    final source = MemorySqlStore(NativeDatabase.memory());
    final target = MemorySqlStore(NativeDatabase.memory());
    addTearDown(source.close);
    addTearDown(target.close);
    var s = await source.startTowerStack(seed: 4, tier: TowerStackTier.starter);
    s = await source.saveTowerStack(
      s,
      TowerStackRun.dropAction(s.replay().top.left),
      activeMs: 10,
    );
    final backup = ProgressBackup.decode(
      (await source.exportProgress()).encode(),
    );
    expect(backup.version, 18);
    expect(backup.coversAllGames, isTrue);
    await target.restoreProgress(backup, RestoreMode.merge);
    final restored = (await target.activeTowerStack())!;
    expect(restored.toRow(), s.toRow());
    s = restored;
    while (s.completedMs == null) {
      s = await target.saveTowerStack(
        s,
        TowerStackRun.dropAction(s.replay().top.left),
        activeMs: s.activeMs + 5,
      );
    }
    expect(
      (await target.completedHistory(
        game: GameDefinition.towerStack,
      )).entries.single.score,
      100,
    );
  });

  testWidgets('Vietnamese practice at 200% drops a block', (tester) async {
    final semantics = tester.ensureSemantics();
    final store = MemorySqlStore(NativeDatabase.memory());
    addTearDown(store.close);
    await tester.binding.setSurfaceSize(const Size(320, 1400));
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
        home: TowerStackScreen(initialSeed: 61, store: store),
      ),
    );
    await tester.pumpAndSettle();
    final start = find.text(copy.tutorial);
    await tester.ensureVisible(start);
    await tester.tap(start);
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 1250));
    final drop = find.text(copy.towerStackDrop);
    await tester.ensureVisible(drop);
    await tester.tap(drop);
    await tester.pump(const Duration(milliseconds: 500));
    expect(
      find.text(copy.towerStackStatus(1, 8)).evaluate().isNotEmpty ||
          find.text(copy.towerStackMissed(0)).evaluate().isNotEmpty,
      isTrue,
    );
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    semantics.dispose();
  });
}
