import 'package:cognivia/app/premium_games.dart';
import 'package:cognivia/core/design/cognivia_theme.dart';
import 'package:cognivia/core/design/skill_palette.dart';
import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/games/framework/choice_run.dart';
import 'package:cognivia/games/framework/choice_training_screen.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/framework/play/play.dart';
import 'package:cognivia/games/logic/number_sequence_screen.dart';
import 'package:cognivia/games/memory/object_recall_screen.dart';
import 'package:cognivia/games/patterns/shape_sequence_screen.dart';
import 'package:cognivia/games/spatial/cube_counting_screen.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Games whose board is "pick one", by id. Every one of them goes through
/// the checks in play_pick_games_test.dart.
const pickGames = [
  'PAT02', 'PAT03', 'PAT05', 'PAT06', 'PAT08', 'PAT09', 'PAT10', //
  'PAT11', 'PAT12', 'PAT14', 'PAT15', 'LOG03', //
  'SPA02', 'SPA03', 'SPA07', 'SPA09', 'SPA12', 'SPA14', //
];

GameDefinition gameOf(String id) =>
    GameDefinition.values.firstWhere((game) => game.id == id);

Widget gameScreen(GameDefinition game, MemorySqlStore store, {int seed = 11}) =>
    GameSkillScope(
      skill: game.primary,
      game: game,
      child: switch (game.id) {
        'PAT02' => ShapeSequenceScreen(initialSeed: seed, store: store),
        'SPA02' => CubeCountingScreen(initialSeed: seed, store: store),
        'LOG02' => NumberSequenceScreen(initialSeed: seed, store: store),
        'MEM04' => ObjectRecallScreen(initialSeed: seed, store: store),
        _ => premiumGameScreen(game, seed: seed, store: store),
      },
    );

/// How a game is looked at.
class PlayView {
  const PlayView({
    this.locale = const Locale('en'),
    this.size = const Size(390, 844),
    this.text = 1,
    this.brightness = Brightness.light,
    this.highContrast = false,
    this.still = true,
  });

  final Locale locale;
  final Size size;
  final double text;
  final Brightness brightness;
  final bool highContrast, still;

  AppLocalizations get copy => lookupAppLocalizations(locale);
}

Future<void> openGame(
  WidgetTester tester,
  GameDefinition game,
  MemorySqlStore store, {
  PlayView view = const PlayView(),
  int seed = 11,
  int? tier,
  Key? root,
}) async {
  tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
  tester.view
    ..physicalSize = view.size
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final screen = gameScreen(game, store, seed: seed);
  Future<void> show(Widget home) => tester.pumpWidget(
    RepaintBoundary(
      key: root,
      child: MaterialApp(
        key: UniqueKey(),
        debugShowCheckedModeBanner: false,
        locale: view.locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        theme: cogniviaTheme(view.brightness, highContrast: view.highContrast),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(view.text),
            highContrast: view.highContrast,
            disableAnimations: view.still,
          ),
          child: child!,
        ),
        home: home,
      ),
    ),
  );
  await show(screen);
  await settle(tester);
  if (tier == null) return;
  // A saved session at the wished tier; the game opens on it, paused.
  final dynamic start = choiceScreen(tester).actions.start(seed, tier);
  await start;
  await show(gameScreen(game, store, seed: seed));
  await settle(tester);
  await tapText(tester, view.copy.resume);
}

/// The game's shared screen, whatever its types are.
dynamic choiceScreen(WidgetTester tester) =>
    tester.widget(find.byWidgetPredicate((w) => w is ChoiceTrainingScreen));

/// The run as the store has it, or null before the first session.
Future<RoundRun?> savedRun(WidgetTester tester, {bool latest = false}) async {
  final dynamic actions = choiceScreen(tester).actions;
  final dynamic session = await (latest ? actions.latest() : actions.active());
  return session == null ? null : session.replay() as RoundRun;
}

/// Games with a clock of their own never settle; a second is enough.
Future<void> settle(WidgetTester tester, [int ms = 1000]) async {
  for (var t = 0; t < ms; t += 50) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

Future<void> tapText(WidgetTester tester, String text) async {
  final button = find.text(text);
  await tester.ensureVisible(button.last);
  await tester.pump();
  await tester.tap(button.last);
  await settle(tester);
}

/// Anything a screen reader says that contains [text].
Finder spoken(String text) =>
    find.bySemanticsLabel(RegExp(RegExp.escape(text)));

Finder pieces() => find.byType(PlayPiece);

/// The piece for option [index] of a "pick one" board.
Finder option(int index) => find.byKey(ValueKey('pick-$index'));

/// Taps the piece for option [index].
Future<void> tapPiece(WidgetTester tester, int index, [int ms = 600]) async {
  final piece = option(index);
  await tester.ensureVisible(piece);
  await tester.pump();
  await tester.tap(piece);
  await settle(tester, ms);
}
