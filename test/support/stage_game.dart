import 'package:cognivia/app/premium_games.dart';
import 'package:cognivia/core/design/cognivia_theme.dart';
import 'package:cognivia/core/design/skill_palette.dart';
import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/framework/play/play.dart';
import 'package:cognivia/games/attention/color_conflict_screen.dart';
import 'package:cognivia/games/attention/focus_target_screen.dart';
import 'package:cognivia/games/patterns/pattern_matrix_screen.dart';
import 'package:cognivia/games/problem_solving/tower_hanoi_screen.dart';
import 'package:cognivia/games/problem_solving/water_sort_screen.dart';
import 'package:cognivia/games/spatial/mental_rotation_screen.dart';
import 'package:cognivia/games/attention/visual_search_screen.dart';
import 'package:cognivia/games/language/anagram_screen.dart';
import 'package:cognivia/games/logic/logic_grid_screen.dart';
import 'package:cognivia/games/logic/mini_sudoku_screen.dart';
import 'package:cognivia/games/math/multiplication_rush_screen.dart';
import 'package:cognivia/games/math/quick_addition_screen.dart';
import 'package:cognivia/games/memory/card_match_screen.dart';
import 'package:cognivia/games/memory/sequence_recall_screen.dart';
import 'package:cognivia/games/speed/reaction_tap_screen.dart';
import 'package:cognivia/games/math/quick_subtraction_screen.dart';
import 'package:cognivia/games/multitasking/dual_task_screen.dart';
import 'package:cognivia/games/multitasking/task_switching_screen.dart';
import 'package:cognivia/games/speed/quick_match_screen.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// The clock of the test, which runs with its frames.
Duration testNow() => Duration(
  microseconds: TestWidgetsFlutterBinding.instance.clock
      .now()
      .microsecondsSinceEpoch,
);

/// The screen of any game on a shared stage, free or premium.
Widget stageScreen(
  GameDefinition game, {
  required int seed,
  required MemorySqlStore store,
}) => switch (game.id) {
  'SPD02' => QuickMatchScreen(initialSeed: seed, store: store),
  'MUL09' => TaskSwitchingScreen(initialSeed: seed, store: store),
  'ATT01' => FocusTargetScreen(initialSeed: seed, store: store),
  'ATT03' => VisualSearchScreen(initialSeed: seed, store: store),
  'LAN02' => AnagramScreen(initialSeed: seed, store: store),
  'MAT02' => QuickSubtractionScreen(initialSeed: seed, store: store),
  'MAT03' => MultiplicationRushScreen(initialSeed: seed, store: store),
  'MEM02' => SequenceRecallScreen(initialSeed: seed, store: store),
  'MEM03' => CardMatchScreen(initialSeed: seed, store: store),
  'SPD01' => ReactionTapScreen(initialSeed: seed, store: store, now: testNow),
  'MAT01' => QuickAdditionScreen(initialSeed: seed, store: store),
  'ATT02' => ColorConflictScreen(initialSeed: seed, store: store, now: testNow),
  'SPA01' => MentalRotationScreen(initialSeed: seed, store: store),
  'PAT01' => PatternMatrixScreen(initialSeed: seed, store: store),
  'MUL01' => DualTaskScreen(
    initialSeed: seed,
    store: store,
    nowMs: () => testNow().inMilliseconds,
  ),
  'LOG01' => LogicGridScreen(initialSeed: seed, store: store),
  'LOG06' => MiniSudokuScreen(initialSeed: seed, store: store),
  'PRB01' => TowerOfHanoiScreen(initialSeed: seed, store: store),
  'PRB02' => WaterSortScreen(initialSeed: seed, store: store),
  _ => premiumGameScreen(game, seed: seed, store: store),
};

/// Opens games of the shared stages through their real screens.
class StageGame {
  /// Waits for things to come to rest; some games never do.
  Future<void> settle() async {
    for (var t = 0; t < 40; t++) {
      await tester.pump(const Duration(milliseconds: 100));
      if (!tester.binding.hasScheduledFrame) return;
    }
  }

  StageGame(this.tester) : store = MemorySqlStore(NativeDatabase.memory()) {
    addTearDown(store.close);
  }

  final WidgetTester tester;
  final MemorySqlStore store;

  /// Round the whole app, for pictures.
  final root = GlobalKey();
  var copy = lookupAppLocalizations(const Locale('en'));

  Future<void> open(
    String id, {
    Locale locale = const Locale('en'),
    Size size = const Size(390, 844),
    double text = 1,
    Brightness brightness = Brightness.light,
    bool highContrast = false,
    bool still = false,
    int seed = 11,
  }) async {
    copy = lookupAppLocalizations(locale);
    final game = GameDefinition.values.firstWhere((game) => game.id == id);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      RepaintBoundary(
        key: root,
        child: MaterialApp(
          key: UniqueKey(),
          locale: locale,
          debugShowCheckedModeBanner: false,
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          theme: cogniviaTheme(brightness, highContrast: highContrast),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(text),
              highContrast: highContrast,
              disableAnimations: still,
            ),
            child: child!,
          ),
          home: GameSkillScope(
            skill: game.primary,
            game: game,
            child: stageScreen(game, seed: seed, store: store),
          ),
        ),
      ),
    );
    await settle();
  }

  Future<void> press(Finder finder) async {
    await tester.ensureVisible(finder);
    await settle();
    await tester.tap(finder);
    await settle();
  }

  /// Presses the first of [labels] that is on the screen, if any.
  Future<bool> pressAny(List<String> labels) async {
    for (final label in labels) {
      if (find.text(label).evaluate().isEmpty) continue;
      await press(find.text(label).first);
      return true;
    }
    return false;
  }

  /// To the first board that takes answers, in a practice round.
  Future<void> practise() async {
    await press(
      find.text(
        [
          copy.tutorial,
          copy.colorExamples,
          copy.practice,
          copy.logicPracticeStart,
        ].firstWhere((text) => find.text(text).evaluate().isNotEmpty),
      ),
    );
    await pressAny([
      copy.timedChoiceStart,
      copy.attentionSwitchShow,
      copy.mathSprintStart,
      // The language of the words comes first.
      copy.english,
    ]);
    // Notes over the first board.
    final notes = find.descendant(
      of: find.byType(BottomSheet),
      matching: find.byType(FilledButton),
    );
    if (notes.evaluate().isNotEmpty) await press(notes);
  }

  PlayFrame get frame => tester.widget<PlayFrame>(find.byType(PlayFrame));
}

/// The checks every converted game has to pass, whatever its rules.
void stageChecks(List<String> ids) {
  for (final id in ids) {
    testWidgets('$id fits 320 px in long and right-to-left languages', (
      tester,
    ) async {
      final game = StageGame(tester);
      for (final code in ['de', 'ar', 'vi', 'ru', 'fr', 'th', 'ja', 'hi']) {
        await game.open(
          id,
          locale: Locale(code),
          size: const Size(320, 640),
          brightness: Brightness.dark,
        );
        await game.practise();
        expect(find.byType(PlayFrame), findsOneWidget, reason: code);
        expect(tester.takeException(), isNull, reason: code);
      }
    });

    testWidgets('$id holds up large, high contrast, still and sideways', (
      tester,
    ) async {
      final game = StageGame(tester);
      for (final (size, text, high, still) in const [
        (Size(320, 640), 2.0, false, false),
        (Size(360, 760), 2.0, true, true),
        (Size(740, 340), 1.0, false, false),
        (Size(740, 340), 2.0, false, false),
        (Size(1180, 820), 1.0, true, false),
      ]) {
        await game.open(
          id,
          locale: const Locale('de'),
          size: size,
          text: text,
          highContrast: high,
          still: still,
        );
        await game.practise();
        expect(find.byType(PlayFrame), findsOneWidget);
        await game.press(find.byTooltip(game.copy.pause));
        expect(find.text(game.copy.paused), findsOneWidget);
        await game.press(find.text(game.copy.resume));
        expect(find.byType(PlayFrame), findsOneWidget);
        expect(tester.takeException(), isNull, reason: '$size x$text');
      }
    });
  }
}

/// Labels on every control, and targets of at least 48.
void stageTargets(List<String> ids) {
  for (final id in ids) {
    testWidgets('$id meets the tap target and label guidelines', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final game = StageGame(tester);
      await game.open(id, size: const Size(320, 640));
      await game.practise();
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      handle.dispose();
    });
  }
}
