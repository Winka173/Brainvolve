import 'dart:math';

import 'package:cognivia/core/design/cognivia_theme.dart';
import 'package:cognivia/core/design/skill_palette.dart';
import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/language/language_choice.dart';
import 'package:cognivia/games/language/word_builder_screen.dart';
import 'package:cognivia/games/memory/memory_grid_screen.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'play_games.dart' show gameScreen, settle, sizeView;
import 'stage_game.dart' show stageScreen;

/// Starts [game] on its own screen and taps [taps] controls at random, so
/// that [store] holds what a player would leave behind.
Future<void> playAtRandom(
  WidgetTester tester,
  GameDefinition game,
  MemorySqlStore store, {
  required int seed,
  int taps = 8,
}) async {
  final random = Random(seed);
  sizeView(tester, const Size(390, 1400));
  tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
  const locale = Locale('vi');
  final copy = lookupAppLocalizations(locale);
  await tester.pumpWidget(
    MaterialApp(
      key: UniqueKey(),
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      theme: cogniviaTheme(Brightness.light),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: true),
        child: child!,
      ),
      home: GameSkillScope(
        skill: game.primary,
        game: game,
        child: switch (game.id) {
          'MEM01' => MemoryGridScreen(sessionStore: store, initialSeed: seed),
          'LAN01' => WordBuilderScreen(initialSeed: seed, store: store),
          'LOG02' || 'SPA02' || 'PAT02' => gameScreen(game, store, seed: seed),
          _ => stageScreen(game, seed: seed, store: store),
        },
      ),
    ),
  );
  await settle(tester, 800);
  final start = [
    copy.start,
    copy.colorStart,
    copy.patternStart,
    copy.dualStart,
    copy.logicStart,
  ].map(find.text).firstWhere((text) => text.evaluate().isNotEmpty);
  await tester.ensureVisible(start.last);
  await tester.pump();
  await tester.tap(start.last);
  await settle(tester, 600);
  final picker = find.byType(ContentLanguagePicker);
  if (picker.evaluate().isNotEmpty) {
    await tester.tap(
      find.descendant(of: picker, matching: find.byType(FilledButton)).first,
    );
    await settle(tester, 400);
  }
  final controls = find.byWidgetPredicate(
    (widget) =>
        widget is InkResponse &&
            (widget.onTap != null || widget.onTapDown != null) ||
        widget is GestureDetector &&
            (widget.onTap != null || widget.onTapDown != null),
  );
  for (var tap = 0; tap < taps; tap++) {
    final boxes = [
      for (final element in controls.hitTestable().evaluate())
        tester.getCenter(find.byWidget(element.widget).first),
    ].where((at) => at.dy > 60).toList(); // Not the pause button.
    if (boxes.isNotEmpty) {
      await tester.tapAt(boxes[random.nextInt(boxes.length)]);
    }
    await settle(tester, 250);
  }
}
