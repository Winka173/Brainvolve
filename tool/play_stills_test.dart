// Stills of converted games, driven through the real screens: playing, right
// and wrong, one PNG each. A contact sheet comes from play_stills_sheet.py.
//
//   OUT=<dir> GAMES=PAT02,LAN03 [DARK=1] [SIZE=360x760] [TEXT=2] [LANG=vi]
//   [HC=1] [TIER=1] [SEED=11] flutter test --no-pub tool/play_stills_test.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/games/framework/play/play.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import '../test/support/play_games.dart';
import '../test/support/recall_games.dart';
import 'play_films_test.dart' show loadFonts;

void main() {
  final env = Platform.environment;
  final out = env['OUT'] ?? 'build/stills';
  final ids = (env['GAMES'] ?? pickGames.join(',')).split(',');
  final dims = (env['SIZE'] ?? '360x760').split('x').map(double.parse);
  final code = (env['LANG_CODE'] ?? 'vi').split('_');
  final dark = env['DARK'] == '1';
  final view = PlayView(
    size: Size(dims.first, dims.last),
    text: double.parse(env['TEXT'] ?? '1'),
    locale: Locale(code.first),
    brightness: dark ? Brightness.dark : Brightness.light,
    highContrast: env['HC'] == '1',
  );
  final tier = int.parse(env['TIER'] ?? '1');
  final seed = int.parse(env['SEED'] ?? '11');
  setUpAll(loadFonts);

  for (final id in ids) {
    testWidgets('stills $id', (tester) async {
      Directory(out).createSync(recursive: true);
      final store = MemorySqlStore(NativeDatabase.memory());
      addTearDown(store.close);
      final root = GlobalKey();
      Future<void> still(String name) => tester.runAsync(() async {
        final box =
            root.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final image = await box.toImage(pixelRatio: 1.5);
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        File(
          '$out/$id-${dark ? 'dark' : 'light'}-$name.png',
        ).writeAsBytesSync(bytes!.buffer.asUint8List());
      });
      await openGame(
        tester,
        gameOf(id),
        store,
        view: view,
        seed: seed,
        tier: tier,
        root: root,
      );
      await playStills(tester, id, still);
    });
  }
}

/// Plays the first round right and the second wrong.
Future<void> playStills(
  WidgetTester tester,
  String id,
  Future<void> Function(String name) still,
) async {
  await still('play');
  if (recallGames.contains(id)) {
    await toRecall(tester);
    await recall(tester, right: true, midway: () => still('answer'));
    await still('right');
    if (id == 'MEM20') return;
    await settle(tester, 2500);
    if (find.text(viewCopy(tester).sequenceNextRound).evaluate().isNotEmpty) {
      await tapText(tester, viewCopy(tester).sequenceNextRound);
    }
    if (!recallGames.take(7).contains(id)) {
      await toRecall(tester);
      await still('hidden');
    } else {
      await pressMain(tester);
      await still('hidden');
      await settle(tester, 6000);
      await pressMain(tester);
    }
    await recall(tester, right: false);
    await still('wrong');
    return;
  }
  await solve(tester, right: true, ms: 400);
  await still('right');
  await settle(tester, 1500);
  await solve(tester, right: false);
  await still('wrong');
}

AppLocalizations viewCopy(WidgetTester tester) =>
    AppLocalizations.of(tester.element(find.byType(PlayFrame)));
