// Stills of the games with stages of their own, light and dark.
//
//   OUT=<dir> IDS=MEM02,SPD01 [MODES=light,dark] [LANG_CODE=vi]
//   [SIZE=390x844] [TEXT=2] [HC=1] [TIER=2] [ONLY=play,right]
//   flutter test --no-pub tool/play_own_test.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:cognivia/games/framework/shake_to_undo.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import '../test/support/own_games.dart';
import '../test/support/stage_game.dart';
import 'play_films_test.dart' show loadFonts;

void main() {
  final env = Platform.environment;
  final out = env['OUT'] ?? 'build/play-own';
  final dims = (env['SIZE'] ?? '390x844').split('x').map(double.parse);
  final only = env['ONLY']?.split(',').toSet();

  setUpAll(loadFonts);
  setUpAll(() => ShakeToUndo.enabled = false);

  for (final id in (env['IDS'] ?? ownGames.join(',')).split(',')) {
    for (final mode in (env['MODES'] ?? 'light,dark').split(',')) {
      testWidgets('stills $id $mode', (tester) async {
        Directory(out).createSync(recursive: true);
        final game = StageGame(tester);
        await game.open(
          id,
          locale: Locale(env['LANG_CODE'] ?? 'vi'),
          size: Size(dims.first, dims.last),
          text: double.parse(env['TEXT'] ?? '1'),
          highContrast: env['HC'] == '1',
          brightness: mode == 'dark' ? Brightness.dark : Brightness.light,
        );
        final done = <String>{};
        await OwnDriver(
          tester,
          game.copy,
          game.store,
          id: id,
          tier: int.parse(env['TIER'] ?? '0'),
          shot: (name) async {
            if (only?.contains(name) == false || !done.add(name)) return;
            await tester.runAsync(() async {
              final box =
                  find.byKey(game.root).evaluate().single.renderObject!
                      as RenderRepaintBoundary;
              final image = await box.toImage(pixelRatio: 1.5);
              final bytes = await image.toByteData(
                format: ui.ImageByteFormat.png,
              );
              image.dispose();
              File(
                '$out/$id-$mode-$name.png',
              ).writeAsBytesSync(bytes!.buffer.asUint8List());
            });
          },
        ).play();
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(seconds: 5));
      }, timeout: const Timeout(Duration(minutes: 5)));
    }
  }
}
