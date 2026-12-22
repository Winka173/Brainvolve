// Stills of the games on the shared stages (stream, cells, keypad, slots),
// through their real screens with an in-memory store: playing, right, wrong,
// the review and the result.
//
//   OUT=<dir> IDS=SPD03,SPD04 [DARK=1] [LANG_CODE=vi] [SIZE=390x844] [TEXT=2]
//   [HC=1] [TIER=2] [TIMED=0] [ONLY=play,right] [RATIO=2]
//   flutter test --no-pub tool/play_stages_test.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:cognivia/core/design/cognivia_theme.dart';
import 'package:cognivia/core/design/skill_palette.dart';
import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/framework/play/play.dart';
import 'package:cognivia/games/framework/shake_to_undo.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import '../test/support/stage_game.dart' show stageScreen;
import 'play_films_test.dart' show loadFonts;
import 'play_stage_drivers.dart';

final _env = Platform.environment;

void main() {
  final out = _env['OUT'] ?? 'build/play-stages';
  final ids = (_env['IDS'] ?? 'SPD03').split(',');
  final dims = (_env['SIZE'] ?? '390x844').split('x').map(double.parse);
  final size = Size(dims.first, dims.last);
  final text = double.parse(_env['TEXT'] ?? '1');
  final dark = _env['DARK'] == '1';
  final high = _env['HC'] == '1';
  final code = _env['LANG_CODE'] ?? 'vi';
  final only = _env['ONLY']?.split(',').toSet();
  final locale = Locale(code);

  setUpAll(loadFonts);
  setUpAll(() => ShakeToUndo.enabled = false);

  for (final id in ids) {
    testWidgets('stills $id', (tester) async {
      tester.view
        ..physicalSize = size
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      Directory(out).createSync(recursive: true);
      final store = MemorySqlStore(NativeDatabase.memory());
      addTearDown(store.close);
      final game = GameDefinition.values.firstWhere((g) => g.id == id);
      final root = GlobalKey();
      await tester.pumpWidget(
        RepaintBoundary(
          key: root,
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            locale: locale,
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            theme: cogniviaTheme(
              dark ? Brightness.dark : Brightness.light,
              highContrast: high,
            ),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: TextScaler.linear(text),
                highContrast: high,
              ),
              child: child!,
            ),
            home: GameSkillScope(
              skill: game.primary,
              game: game,
              child: SkillTheme(
                skill: game.primary,
                child: stageScreen(game, seed: 11, store: store),
              ),
            ),
          ),
        ),
      );
      final done = <String>{};
      final drive = StageDriver(
        tester,
        lookupAppLocalizations(locale),
        id: id,
        tier: int.parse(_env['TIER'] ?? '0'),
        timed: _env['TIMED'] != '0',
        languageCode: code,
        shot: (name) async {
          if (only?.contains(name) == false || !done.add(name)) return;
          await tester.runAsync(() async {
            final box =
                root.currentContext!.findRenderObject()!
                    as RenderRepaintBoundary;
            final image = await box.toImage(
              pixelRatio: double.parse(_env['RATIO'] ?? '2'),
            );
            final bytes = await image.toByteData(
              format: ui.ImageByteFormat.png,
            );
            image.dispose();
            File(
              '$out/$id-${dark ? 'dark' : 'light'}-$name.png',
            ).writeAsBytesSync(bytes!.buffer.asUint8List());
          });
        },
      );
      await drive.play();
      expect(find.byType(PlayFrame).evaluate().length, lessThan(2));
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 5));
    }, timeout: const Timeout(Duration(minutes: 5)));
  }
}
