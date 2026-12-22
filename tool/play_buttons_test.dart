// Stills of Home, the games list and the page before a game, to compare their
// controls with those in a game (tool/play_films_test.dart).
//
//   OUT=<dir> [DARK=1] [LANG_CODE=en] [TEXT=1] [SIZE=390x844]
//   flutter test --no-pub tool/play_buttons_test.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:cognivia/app/cognivia_app.dart';
import 'package:cognivia/app/premium_games.dart';
import 'package:cognivia/core/design/cognivia_theme.dart';
import 'package:cognivia/core/design/skill_palette.dart';
import 'package:cognivia/core/storage/app_settings.dart';
import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/backup_files_native.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import 'play_films_test.dart' show loadFonts;

final _env = Platform.environment;

void main() {
  final out = _env['OUT'] ?? 'build/play-buttons';
  final dims = (_env['SIZE'] ?? '390x844').split('x').map(double.parse);
  final size = Size(dims.first, dims.last);
  final text = double.parse(_env['TEXT'] ?? '1');
  final dark = _env['DARK'] == '1';
  final code = _env['LANG_CODE'] ?? 'en';
  final copy = lookupAppLocalizations(Locale(code));
  final root = GlobalKey();

  setUpAll(loadFonts);

  Future<void> still(WidgetTester tester, String name) =>
      tester.runAsync(() async {
        final box =
            root.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final image = await box.toImage(pixelRatio: 2);
        final data = await image.toByteData(format: ui.ImageByteFormat.png);
        Directory(out).createSync(recursive: true);
        File(
          '$out/$name-${dark ? 'dark' : 'light'}.png',
        ).writeAsBytesSync(data!.buffer.asUint8List());
      });

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 6; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 120)),
      );
      await tester.pump(const Duration(milliseconds: 400));
    }
  }

  void frame(WidgetTester tester) {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = text;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
  }

  testWidgets('home and list', (tester) async {
    frame(tester);
    final store = MemorySqlStore(NativeDatabase.memory());
    addTearDown(store.close);
    await store.updateSettings(
      SettingsChange(
        language: AppLanguage.values.firstWhere((l) => l.code == code),
        appearance: dark ? AppAppearance.dark : AppAppearance.light,
        trainingSetupSeen: true,
      ),
    );
    await tester.pumpWidget(
      RepaintBoundary(
        key: root,
        child: CogniviaApp(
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
      ),
    );
    await settle(tester);
    await still(tester, 'home');
    await tester.tap(find.text(copy.gameLibrary).last);
    await settle(tester);
    await still(tester, 'list');
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('before a game', (tester) async {
    frame(tester);
    final store = MemorySqlStore(NativeDatabase.memory());
    addTearDown(store.close);
    final game = GameDefinition.values.firstWhere(
      (g) => g.id == (_env['ID'] ?? 'PAT02'),
    );
    await tester.pumpWidget(
      RepaintBoundary(
        key: root,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          locale: Locale(code),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          theme: cogniviaTheme(dark ? Brightness.dark : Brightness.light),
          home: GameSkillScope(
            skill: game.primary,
            game: game,
            child: SkillTheme(
              skill: game.primary,
              child: premiumGameScreen(game, seed: 11, store: store),
            ),
          ),
        ),
      ),
    );
    await settle(tester);
    await still(tester, 'instructions');
  });
}
