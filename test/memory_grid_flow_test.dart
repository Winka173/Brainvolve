import 'package:cognivia/games/framework/play/play.dart';
import 'package:cognivia/app/cognivia_app.dart';
import 'package:cognivia/core/storage/app_settings.dart';
import 'package:cognivia/core/storage/backup_files_native.dart';
import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/games/memory/memory_board_view.dart';
import 'package:cognivia/games/memory/memory_grid_rules.dart';
import 'package:cognivia/games/memory/memory_grid_screen.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Finds a control by its visible text, or by its accessible label for
/// home game cards, which show the title and announce the play action.
Finder labelled(String label) {
  final text = find.text(label);
  return text.evaluate().isNotEmpty ? text : find.bySemanticsLabel(label);
}

Future<void> press(WidgetTester tester, String label) async {
  final button = labelled(label);
  await tester.ensureVisible(button);
  await tester.pump();
  await tester.tap(button);
  await tester.pumpAndSettle();
}

Future<void> mountApp(WidgetTester tester, MemorySqlStore store) async {
  tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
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
  await tester.pumpAndSettle();
}

Future<void> openGame(WidgetTester tester, MemorySqlStore store) async {
  await mountApp(tester, store);
  await press(tester, 'Play Memory Grid');
}

List<int> readTargets(int count) => [
  for (var index = 0; index < count; index++)
    if (find.byKey(ValueKey('memory-target-$index')).evaluate().isNotEmpty)
      index,
];

Future<void> selectCell(WidgetTester tester, int index) async {
  final cell = find.byKey(ValueKey('memory-cell-$index'));
  await tester.ensureVisible(cell);
  await tester.pump();
  await tester.tap(cell);
  await tester.pump();
}

/// With a screen reader on, every board waits for the Next button.
void moveOnByHand(WidgetTester tester) {
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      const FakeAccessibilityFeatures(accessibleNavigation: true);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
}

void main() {
  testWidgets(
    'primary tabs open the existing screens at 200 percent Vietnamese text',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 780));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final store = MemorySqlStore(NativeDatabase.memory());
      addTearDown(store.close);
      await store.updateSettings(
        const SettingsChange(language: AppLanguage.vietnamese),
      );
      await mountApp(tester, store);

      for (final (tab, page) in [
        ('Luyện tập', 'Luyện tập hằng ngày'),
        ('Trò chơi', 'Trò chơi'),
        ('Thống kê', 'Thống kê'),
        ('Hành trình', 'Hành trình'),
      ]) {
        await tester.tap(
          find.byWidgetPredicate(
            (widget) => widget is NavigationDestination && widget.label == tab,
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text(page), findsWidgets);
        expect(tester.takeException(), isNull);
      }
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(labelled('Chơi Ô nhớ vị trí'), findsOneWidget);
    },
  );

  late MemorySqlStore store;
  setUp(() => store = MemorySqlStore(NativeDatabase.memory()));
  tearDown(() => store.close());

  testWidgets(
    'active time excludes pause, background and between-round feedback',
    (tester) async {
      moveOnByHand(tester);
      var tick = 0;
      Future<void> mount() async {
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: MemoryGridScreen(
              sessionStore: store,
              elapsedMilliseconds: () => tick,
            ),
          ),
        );
        await tester.pumpAndSettle();
      }

      await mount();
      await press(tester, 'Self-paced preview');
      await press(tester, 'Start session');
      tick += 2000;
      await tester.tap(find.byTooltip('Pause'));
      await tester.pumpAndSettle();
      expect((await store.active())!.activeMs, 2000);
      tick += 35000;
      await press(tester, 'Resume');
      tick += 1000;
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      tick += 45000;
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect((await store.active())!.activeMs, 3000);

      await tester.pumpWidget(const SizedBox.shrink());
      await mount();
      tick += 50000;
      await press(tester, 'Resume');
      for (var round = 1; round <= MemoryRun.roundCount; round++) {
        tick += 1500;
        final targets = readTargets(9);
        await press(tester, 'Hide marks');
        tick += 500;
        for (final target in targets) {
          await selectCell(tester, target);
        }
        await press(tester, 'Check answer');
        tick += 60000;
        await press(
          tester,
          round == MemoryRun.roundCount ? 'See results' : 'Next round',
        );
      }
      final result = (await store.latestResult())!;
      expect(result.toRun().score, 500);
      expect(result.activeMs, 13000);
    },
  );

  testWidgets(
    'an unavailable store allows practice and offers a working retry',
    (tester) async {
      var opens = 0;
      store = MemorySqlStore.open(() {
        if (++opens <= 2) throw StateError('temporary open failure');
        return NativeDatabase.memory();
      });
      await openGame(tester, store);
      final start = find.widgetWithText(FilledButton, 'Start session');
      expect(tester.widget<FilledButton>(start).onPressed, isNull);
      await press(tester, 'Try a practice round');
      await press(tester, 'Hide marks');
      await press(tester, 'Check answer');
      await press(tester, 'Done with practice');
      await press(tester, 'Reload saved session');
      expect(tester.widget<FilledButton>(start).onPressed, isNotNull);
      expect(opens, 3);
    },
  );

  testWidgets(
    'verified self-paced results suggest a tier without overriding manual play',
    (tester) async {
      for (var seed = 1; seed <= 3; seed++) {
        var session = await store.start(
          seed: seed,
          tier: MemoryTier.starter,
          selfPaced: true,
        );
        while (!session.isComplete) {
          session = await store.saveAnswer(
            session,
            session.toRun().board.targets,
          );
        }
      }
      await openGame(tester, store);
      final choices = find.byType(ChoiceChip);
      expect(tester.widget<ChoiceChip>(choices.at(0)).selected, isTrue);
      expect(tester.widget<ChoiceChip>(choices.at(1)).selected, isFalse);
      expect(find.text('Use this self-paced difficulty'), findsOneWidget);
      await press(tester, 'Use this self-paced difficulty');
      expect(tester.widget<ChoiceChip>(choices.at(1)).selected, isTrue);
      expect(
        tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value,
        isTrue,
      );
      await press(tester, 'Start session');
      final saved = await store.active();
      expect(saved?.tier, MemoryTier.standard);
      expect(saved?.selfPaced, isTrue);
    },
  );

  testWidgets('a restored timed round shows its marks again on Resume', (
    tester,
  ) async {
    moveOnByHand(tester);
    await openGame(tester, store);
    await press(tester, 'Start session');
    final targets = readTargets(9);
    await tester.pump(const Duration(seconds: 10));
    await tester.pumpAndSettle();
    expect(find.text('Check answer'), findsOneWidget);
    for (final target in targets) {
      await selectCell(tester, target);
    }
    await press(tester, 'Check answer');
    await press(tester, 'Next round');
    await tester.pump(const Duration(seconds: 10));
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox.shrink());
    await openGame(tester, store);
    expect(find.text('Saved session · Round 2 of 5'), findsOneWidget);
    await press(tester, 'Resume');
    expect(readTargets(9), isNotEmpty);
    expect(find.bySemanticsLabel('Round 2 of 5'), findsOneWidget);
  });

  testWidgets(
    'reopening the game offers the saved round and keeps preview mode',
    (tester) async {
      moveOnByHand(tester);
      await openGame(tester, store);
      await press(tester, 'Self-paced preview');
      await press(tester, 'Start session');
      final targets = readTargets(9);
      await press(tester, 'Hide marks');
      for (final target in targets) {
        await selectCell(tester, target);
      }
      await press(tester, 'Check answer');
      expect(find.text('All marks found'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
      await openGame(tester, store);
      expect(find.text('Saved session · Round 2 of 5'), findsOneWidget);
      expect(readTargets(9), isEmpty);
      await press(tester, 'Resume');
      expect(find.bySemanticsLabel('Round 2 of 5'), findsOneWidget);
      expect(find.text('Hide marks'), findsOneWidget);
    },
  );

  testWidgets('keyboard focus can select and clear a recall cell', (
    tester,
  ) async {
    await openGame(tester, store);
    await press(tester, 'Try a practice round');
    await press(tester, 'Hide marks');
    const firstKey = ValueKey('memory-cell-0');
    Key? focusedCell() => FocusManager.instance.primaryFocus?.context
        ?.findAncestorWidgetOfExactType<InkWell>()
        ?.key;

    for (
      var attempt = 0;
      attempt < 14 && focusedCell() != firstKey;
      attempt++
    ) {
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
    }
    expect(focusedCell(), firstKey);
    final selected = find.descendant(
      of: find.byKey(firstKey),
      matching: find.byType(DiamondMark),
    );
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pumpAndSettle();
    expect(selected, findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pumpAndSettle();
    expect(selected, findsNothing);
  });

  testWidgets('board stays fixed from preview through feedback', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 820));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await openGame(tester, store);
    await press(tester, 'Try a practice round');
    final board = find.byType(MemoryBoardView);
    final preview = tester.getRect(board);
    await press(tester, 'Hide marks');
    expect(tester.getRect(board), preview);
    await selectCell(tester, 0);
    await press(tester, 'Check answer');
    expect(tester.getRect(board), preview);
  });

  testWidgets('on its side the whole board and Check answer stay in view', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(800, 360);
    addTearDown(tester.view.reset);
    await openGame(tester, store);
    await press(tester, 'Try a practice round');
    await press(tester, 'Hide marks');
    final screen = tester.view.physicalSize / tester.view.devicePixelRatio;
    final board = tester.getRect(find.byType(MemoryBoardView));
    final check = tester.getRect(find.text('Check answer'));
    expect(board.top, greaterThanOrEqualTo(0));
    expect(board.bottom, lessThanOrEqualTo(screen.height));
    expect(check.bottom, lessThanOrEqualTo(screen.height));
    expect(check.top, greaterThanOrEqualTo(0));
  });

  testWidgets('rotating between portrait and landscape never throws', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.view.physicalSize = const Size(360, 800);
    await openGame(tester, store);
    await press(tester, 'Try a practice round');
    for (var i = 0; i < 3; i++) {
      tester.view.physicalSize = const Size(800, 360);
      await tester.pumpAndSettle();
      tester.view.physicalSize = const Size(360, 800);
      await tester.pumpAndSettle();
    }
    await press(tester, 'Hide marks');
    for (var i = 0; i < 3; i++) {
      tester.view.physicalSize = const Size(800, 360);
      await tester.pumpAndSettle();
      tester.view.physicalSize = const Size(360, 800);
      await tester.pumpAndSettle();
    }
    expect(tester.takeException(), isNull);
    expect(find.byType(MemoryBoardView), findsOneWidget);
  });

  testWidgets('self-paced session scores exactly five perfect answers', (
    tester,
  ) async {
    moveOnByHand(tester);
    await openGame(tester, store);
    await press(tester, 'Self-paced preview');
    await press(tester, 'Start session');
    for (var round = 1; round <= 5; round++) {
      expect(find.bySemanticsLabel('Round $round of 5'), findsOneWidget);
      final targets = readTargets(9);
      expect(targets, hasLength(3));
      await press(tester, 'Hide marks');
      expect(readTargets(9), isEmpty);
      await selectCell(tester, targets.first);
      await selectCell(tester, targets.first);
      for (final target in targets) {
        await selectCell(tester, target);
      }
      await press(tester, 'Check answer');
      expect(find.text('All marks found'), findsOneWidget);
      await press(tester, round == 5 ? 'See results' : 'Next round');
    }
    expect(find.text('Session complete'), findsOneWidget);
    expect(find.text('500 / 500'), findsOneWidget);
    expect(find.text('15 / 15'), findsOneWidget);
    await press(tester, 'Done');
    expect(labelled('Play Memory Grid'), findsOneWidget);
    await press(tester, 'Play Memory Grid');
    await press(tester, 'View last result');
    expect(find.text('500 / 500'), findsOneWidget);
  });

  testWidgets('a right answer moves on by itself, a wrong one waits', (
    tester,
  ) async {
    await openGame(tester, store);
    await press(tester, 'Self-paced preview');
    await press(tester, 'Start session');
    final targets = readTargets(9);
    await press(tester, 'Hide marks');
    for (final target in targets) {
      await selectCell(tester, target);
    }
    await tester.tap(find.text('Check answer'));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('All marks found'), findsOneWidget);
    expect(find.text('Next round'), findsNothing);
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Round 2 of 5'), findsOneWidget);
    expect(find.text('Hide marks'), findsOneWidget);
    await press(tester, 'Hide marks');
    await press(tester, 'Check answer');
    expect(find.text('Review your answer'), findsOneWidget);
    await tester.pump(const Duration(seconds: 20));
    expect(find.text('Review your answer'), findsOneWidget);
    await press(tester, 'Next round');
    expect(find.bySemanticsLabel('Round 3 of 5'), findsOneWidget);
    expect((await store.active())!.toRun().perfectRounds, [true, false]);
  });

  testWidgets('timed marks show in full from the first frame of a round', (
    tester,
  ) async {
    await openGame(tester, store);
    await press(tester, 'Start session');
    final targets = readTargets(9);
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    for (final target in targets) {
      await selectCell(tester, target);
    }
    await tester.tap(find.text('Check answer'));
    // Up to the first frame of the next board.
    var frames = 0;
    while (find.bySemanticsLabel('Round 2 of 5').evaluate().isEmpty) {
      await tester.pump(const Duration(milliseconds: 16));
      expect(++frames, lessThan(200));
    }
    expect(readTargets(9), hasLength(3));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 2700));
    expect(readTargets(9), hasLength(3));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pumpAndSettle();
    expect(readTargets(9), isEmpty);
  });

  testWidgets(
    'practice opens at its top after setup was scrolled (1.8x text)',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(360, 640));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      tester.platformDispatcher.textScaleFactorTestValue = 1.8;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await openGame(tester, store);
      await press(tester, 'Try a practice round');
      final scroll = tester.state<ScrollableState>(
        find
            .descendant(
              of: find.byType(MemoryGridScreen),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      expect(scroll.position.pixels, 0);
    },
  );

  testWidgets('practice gives explanations and returns to setup', (
    tester,
  ) async {
    await openGame(tester, store);
    await press(tester, 'Try a practice round');
    expect(
      find.text('This round stays out of your session score.'),
      findsOneWidget,
    );
    final wrong = List.generate(
      9,
      (i) => i,
    ).firstWhere((i) => !readTargets(9).contains(i));
    await press(tester, 'Hide marks');
    await selectCell(tester, wrong);
    await press(tester, 'Check answer');
    expect(find.text('0/3 found · 1 extra'), findsOneWidget);
    expect(find.text('Review your answer'), findsOneWidget);
    await press(tester, 'Done with practice');
    expect(find.text('Start session'), findsOneWidget);
    expect(find.text('Session complete'), findsNothing);
  });

  testWidgets('timed preview is hidden and suspended while app is paused', (
    tester,
  ) async {
    await openGame(tester, store);
    await press(tester, 'Start session');
    expect(readTargets(9), hasLength(3));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();
    expect(find.text('Session paused'), findsOneWidget);
    expect(readTargets(9), isEmpty);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump(const Duration(seconds: 10));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    await press(tester, 'Resume');
    expect(readTargets(9), hasLength(3));
    await tester.pump(const Duration(seconds: 4));
    expect(find.text('Find the marked tiles'), findsOneWidget);
    expect(readTargets(9), isEmpty);
  });

  testWidgets('marks stay at least two seconds after a late pause and Resume', (
    tester,
  ) async {
    await openGame(tester, store);
    await press(tester, 'Start session');
    await tester.pump(const Duration(milliseconds: 1700));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    await tester.tap(labelled('Resume'));
    await tester.pump();
    await tester.pump();
    expect(readTargets(9), hasLength(3));
    await tester.pump(const Duration(milliseconds: 1900));
    expect(readTargets(9), hasLength(3));
  });

  testWidgets('leaving a session requires explicit confirmation', (
    tester,
  ) async {
    await openGame(tester, store);
    await press(tester, 'Try a practice round');
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(
      find.text('Your current session will be discarded.'),
      findsOneWidget,
    );
    await press(tester, 'Keep playing');
    expect(find.text('Remember these tiles'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    final confirm = find.descendant(
      of: find.byType(AlertDialog),
      matching: find.text('Leave'),
    );
    await tester.tap(confirm);
    await tester.pumpAndSettle();
    expect(labelled('Play Memory Grid'), findsOneWidget);
  });

  testWidgets(
    'Vietnamese practice renders with navigation at large text on a narrow screen',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 640));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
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
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text('Language'), 150);
      await press(tester, 'Language');
      await tester.enterText(find.byType(TextField), 'viet');
      await tester.pumpAndSettle();
      await press(tester, 'Tiếng Việt');
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      await press(tester, 'Chơi Ô nhớ vị trí');
      await press(tester, 'Thử một lượt tập');
      expect(find.text('Ghi nhớ các ô này'), findsOneWidget);
      await press(tester, 'Ẩn dấu');
      expect(find.text('Tìm các ô đã có dấu'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
