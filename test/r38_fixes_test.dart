import 'package:cognivia/app/cognivia_app.dart';
import 'package:cognivia/core/cloud/cloud_account.dart';
import 'package:cognivia/core/storage/app_settings.dart';
import 'package:cognivia/core/storage/backup_files_native.dart';
import 'package:cognivia/features/cloud/cloud_screen.dart';
import 'package:cognivia/games/framework/play/play.dart';
import 'package:cognivia/games/language/four_groups_rules.dart';
import 'package:cognivia/games/logic/akari_rules.dart';
import 'package:cognivia/games/logic/futoshiki_rules.dart';
import 'package:cognivia/games/logic/grid_puzzle.dart';
import 'package:cognivia/games/logic/ken_ken_rules.dart';
import 'package:cognivia/games/logic/logic_mines_rules.dart';
import 'package:cognivia/games/logic/nonogram_rules.dart';
import 'package:cognivia/games/logic/skyscrapers_rules.dart';
import 'package:cognivia/games/logic/star_battle_rules.dart';
import 'package:cognivia/games/logic/takuzu_rules.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/grid_game_checks.dart';
import 'support/play_games.dart' show sizeView;
import 'support/stage_game.dart';

/// Findings of the user test of round 38 (docs/user-test/r38-brain.md in
/// Handy-Suite).
void main() {
  group('BRAIN38-02 Check on a grid', () {
    final grids = <String, GridPuzzleRun Function()>{
      'Light Up': () =>
          GridPuzzleRun(AkariDeck(seed: 5, tier: AkariTier.starter).puzzles),
      'Greater Than': () => GridPuzzleRun(
        FutoshikiDeck(seed: 5, tier: FutoshikiTier.starter).puzzles,
        input: GridInput.pad,
      ),
      'Cage Math': () => GridPuzzleRun(
        KenKenDeck(seed: 5, tier: KenKenTier.starter).puzzles,
        input: GridInput.pad,
      ),
      'Logic Mines': () => GridPuzzleRun(
        LogicMinesDeck(seed: 5, tier: LogicMinesTier.starter).puzzles,
      ),
      'Paint by Numbers': () => GridPuzzleRun(
        NonogramDeck(seed: 5, tier: NonogramTier.starter).puzzles,
      ),
      'Skyscrapers': () => GridPuzzleRun(
        SkyscrapersDeck(seed: 5, tier: SkyscrapersTier.starter).puzzles,
        input: GridInput.pad,
      ),
      'Star Places': () => GridPuzzleRun(
        StarBattleDeck(seed: 5, tier: StarBattleTier.starter).puzzles,
      ),
      'Zeros and Ones': () =>
          GridPuzzleRun(TakuzuDeck(seed: 5, tier: TakuzuTier.starter).puzzles),
    };
    for (final MapEntry(key: name, value: open) in grids.entries) {
      test('$name: untouched is 0, part is less than half, solved is 100', () {
        int play(int Function(int actions) take) {
          final run = open();
          while (true) {
            final steps = solveActions(run);
            for (final step in steps.take(take(steps.length))) {
              expect(run.apply(step), isTrue);
            }
            expect(run.apply(GridPuzzleRun.checkAction), isTrue);
            if (run.complete) return run.points;
            expect(run.apply(GridPuzzleRun.advanceAction), isTrue);
          }
        }

        expect(play((_) => 0), 0);
        expect(play((all) => all - 1), inInclusiveRange(20, 50));
        expect(play((all) => all), 100);
      });
    }
  });

  group('BRAIN38-05 pause', () {
    for (final id in ['MUL04', 'MUL05']) {
      for (final (size, text) in const [
        (Size(411, 915), 2.0),
        (Size(320, 568), 2.0),
        (Size(915, 411), 2.0),
        (Size(800, 1280), 2.0),
      ]) {
        testWidgets('$id keeps Resume and Leave in view at $size x$text', (
          tester,
        ) async {
          final game = StageGame(tester);
          await game.open(
            id,
            locale: const Locale('vi'),
            size: size,
            text: text,
            still: true,
          );
          await game.press(find.text(game.copy.start));
          for (final state in const [
            AppLifecycleState.inactive,
            AppLifecycleState.hidden,
            AppLifecycleState.inactive,
            AppLifecycleState.resumed,
          ]) {
            tester.binding.handleAppLifecycleStateChanged(state);
            await game.settle();
          }
          expect(find.byType(PlayPause), findsOneWidget);
          for (final label in [game.copy.resume, game.copy.quit]) {
            expect(find.text(label).hitTestable(), findsOneWidget);
            final box = tester.getRect(find.text(label));
            expect((Offset.zero & size).contains(box.topLeft), isTrue);
            expect((Offset.zero & size).contains(box.bottomRight), isTrue);
          }
          expect(tester.takeException(), isNull);
        });
      }
    }
  });

  testWidgets('BRAIN38-07 four lost guesses do not ask for another try', (
    tester,
  ) async {
    final game = StageGame(tester);
    await game.open('LAN18', still: true);
    await game.press(find.text(game.copy.start));
    var session = (await game.store.activeFourGroups())!;
    final puzzle = session.replay().puzzle;
    // Two words of one group and one of each other: wrong, never "one away".
    List<int> of(int group) => [
      for (final (i, tile) in puzzle.tiles.indexed)
        if (puzzle.groupOf(tile) == group) i,
    ];
    final picks = [...of(0).take(2), of(1).first, of(2).first];
    for (var guess = 0; !session.replay().reviewing; guess++) {
      for (final tile in picks) {
        if (session.replay().selected.contains(tile)) continue;
        await game.press(find.bySemanticsLabel(puzzle.tiles[tile]));
      }
      await game.press(find.text(game.copy.fourGroupsSubmit));
      session = (await game.store.activeFourGroups())!;
      expect(guess, lessThan(8));
    }
    expect(session.replay().mistakes, FourGroupsTier.starter.mistakes);
    expect(find.text(game.copy.fourGroupsMistakes(0)), findsOneWidget);
    expect(find.text(game.copy.fourGroupsWrong).hitTestable(), findsNothing);
  });

  for (final (platform, keys) in const [
    (TargetPlatform.android, false),
    (TargetPlatform.iOS, false),
    (TargetPlatform.windows, true),
  ]) {
    testWidgets(
      'BRAIN38-15 Reaction Tap names keys only with a keyboard',
      (tester) async {
        final game = StageGame(tester);
        await game.open('SPD01', still: true);
        await game.press(find.text(game.copy.start));
        expect(
          find.text(game.copy.reactionControls),
          keys ? findsWidgets : findsNothing,
        );
      },
      variant: TargetPlatformVariant.only(platform),
    );
  }

  for (final (appearance, icons) in const [
    (AppAppearance.light, Brightness.dark),
    (AppAppearance.dark, Brightness.light),
  ]) {
    testWidgets('BRAIN38-04 status bar icons in the ${appearance.name} theme', (
      tester,
    ) async {
      final store = memoryStore();
      sizeView(tester, const Size(411, 915));
      await store.updateSettings(SettingsChange(appearance: appearance));
      await tester.pumpWidget(
        CogniviaApp(
          sessionStore: store,
          logicStore: store,
          colorStore: store,
          additionStore: store,
          additionAssessmentStore: store.additionAssessment,
          rotationStore: store,
          reactionStore: store,
          wordStore: store,
          waterStore: store,
          patternStore: store,
          expansionStore: store,
          dualStore: store,
          settingsStore: store,
          historyStore: store,
          gardenStore: store,
          trainingProgressStore: store,
          dailyTrainingStore: store,
          backupStore: store,
          backupFiles: platformBackupFiles(),
        ),
      );
      final bar = find.byType(NavigationBar);
      final wanted = appearance == AppAppearance.light
          ? Brightness.light
          : Brightness.dark;
      for (var i = 0; i < 100; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await tester.pumpAndSettle();
        if (bar.evaluate().isNotEmpty &&
            Theme.of(tester.element(bar)).brightness == wanted) {
          break;
        }
      }
      expect(SystemChrome.latestStyle?.statusBarIconBrightness, icons);
      expect(SystemChrome.latestStyle?.statusBarBrightness, wanted);

      // A page with a bar of its own, as the daily challenge and settings.
      final copy = AppLocalizations.of(tester.element(bar));
      await tester.tap(find.byTooltip(copy.menuTitle));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text(copy.settingsTitle).last);
      await tester.tap(find.text(copy.settingsTitle).last);
      await tester.pumpAndSettle();
      expect(find.byType(AppBar).hitTestable(), findsOneWidget);
      expect(SystemChrome.latestStyle?.statusBarIconBrightness, icons);
      expect(SystemChrome.latestStyle?.statusBarBrightness, wanted);
    });
  }

  testWidgets('BRAIN38-13 the answer to a restore stands by its button', (
    tester,
  ) async {
    final store = memoryStore();
    final account = (await tester.runAsync(
      () => CloudAccount.signedInForTest(
        rpc: (fn, params) async => null,
        backup: store,
      ),
    ))!;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: CloudScreen(account: account),
      ),
    );
    final copy = AppLocalizations.of(tester.element(find.byType(CloudScreen)));
    await tester.tap(find.text(copy.cloudRestoreTitle));
    await tester.pumpAndSettle();
    await tester.tap(find.text(copy.cloudRestoreTitle).last);
    await tester.pumpAndSettle();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 200)),
    );
    await tester.pumpAndSettle();
    final said = tester.getRect(find.text(copy.cloudRestoreEmpty));
    expect(
      said.top,
      lessThan(tester.getRect(find.text(copy.cloudSignOut)).top),
    );
  });
}
