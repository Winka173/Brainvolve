// Renders real SX5 Slide 7 (Find any game with search) & Slide 8
// (Warm up, train, review the round) screens + 4x pieces for Brainvolve.
//
//   flutter test --no-pub tool/sx5_screens_test.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:cognivia/core/design/cognivia_theme.dart';
import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/features/library/game_library_screen.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/framework/round_review_action.dart';
import 'package:cognivia/games/patterns/pattern_matrix_rules.dart';
import 'package:cognivia/games/patterns/pattern_matrix_screen.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

const double _screenRatio = 3.0; // 360x740 @3x = 1080x2220
const double _pieceRatio = 4.0;

Directory _screensDir() => Directory(
  Platform.environment['SX5_SCREENS_DIR'] ??
      r'C:\Users\Winka\Projects\Handy-Suite\store-shots\_src\brainvolve\sx5',
)..createSync(recursive: true);

Directory _piecesDir() => Directory(
  Platform.environment['SX5_PIECES_DIR'] ??
      r'C:\Users\Winka\Projects\Handy-Suite\store-shots-sx\pieces\brainvolve',
)..createSync(recursive: true);

Future<void> _loadFonts() async {
  Future<void> load(String family, List<String> paths) async {
    final loader = FontLoader(family);
    for (final p in paths) {
      final f = File(p);
      if (f.existsSync()) {
        final bytes = f.readAsBytesSync();
        loader.addFont(Future.value(ByteData.view(bytes.buffer)));
      }
    }
    await loader.load();
  }

  await load('Be Vietnam Pro', [
    'assets/fonts/BeVietnamPro-Regular.ttf',
    'assets/fonts/BeVietnamPro-Medium.ttf',
    'assets/fonts/BeVietnamPro-SemiBold.ttf',
    'assets/fonts/BeVietnamPro-Bold.ttf',
    'assets/fonts/BeVietnamPro-ExtraBold.ttf',
  ]);
  final flutterRoot =
      Platform.environment['FLUTTER_ROOT'] ?? 'C:/Users/Winka/flutter';
  await load('MaterialIcons', [
    '$flutterRoot/bin/cache/artifacts/material_fonts/materialicons-regular.otf',
  ]);
}

Future<void> _shot(
  WidgetTester tester,
  GlobalKey key,
  String name, {
  double ratio = _screenRatio,
  Directory? dir,
}) async {
  await tester.pumpAndSettle();
  await tester.runAsync(() async {
    final render =
        key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final im = await render.toImage(pixelRatio: ratio);
    final bytes = await im.toByteData(format: ui.ImageByteFormat.png);
    File(
      '${(dir ?? _screensDir()).path}/$name.png',
    ).writeAsBytesSync(bytes!.buffer.asUint8List());
    im.dispose();
  });
}

Future<void> _saveRect(
  WidgetTester tester,
  GlobalKey rootKey,
  Finder target,
  String name, {
  double radius = 22,
  EdgeInsets pad = const EdgeInsets.all(6),
}) async {
  final rootRect = tester.getRect(find.byKey(rootKey));
  final raw = tester.getRect(target).shift(-rootRect.topLeft);
  final rect = Rect.fromLTRB(
    (raw.left - pad.left).clamp(0.0, rootRect.width),
    (raw.top - pad.top).clamp(0.0, rootRect.height),
    (raw.right + pad.right).clamp(0.0, rootRect.width),
    (raw.bottom + pad.bottom).clamp(0.0, rootRect.height),
  );
  final render =
      rootKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await tester.runAsync(() async {
    final full = await render.toImage(pixelRatio: _pieceRatio);
    final w = (rect.width * _pieceRatio).round();
    final h = (rect.height * _pieceRatio).round();
    final rec = ui.PictureRecorder();
    final canvas = ui.Canvas(rec);
    final dst = ui.Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble());
    if (radius > 0) {
      canvas.clipRRect(
        ui.RRect.fromRectAndRadius(
          dst,
          ui.Radius.circular(radius * _pieceRatio),
        ),
      );
    }
    final src = ui.Rect.fromLTWH(
      rect.left * _pieceRatio,
      rect.top * _pieceRatio,
      rect.width * _pieceRatio,
      rect.height * _pieceRatio,
    );
    canvas.drawImageRect(
      full,
      src,
      dst,
      ui.Paint()..filterQuality = ui.FilterQuality.high,
    );
    final out = await rec.endRecording().toImage(w, h);
    final bytes = await out.toByteData(format: ui.ImageByteFormat.png);
    File(
      '${_piecesDir().path}/$name.png',
    ).writeAsBytesSync(bytes!.buffer.asUint8List());
    full.dispose();
    out.dispose();
  });
}

void main() {
  setUpAll(() async {
    await _loadFonts();
  });

  for (final lang in ['en', 'vi']) {
    testWidgets('brainvolve sx5 $lang', (tester) async {
      final rootKey = GlobalKey();
      tester.view.physicalSize = const Size(360, 740);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      // Slide 7: Visible games search + skill filter on GameLibraryScreen
      await tester.pumpWidget(
        RepaintBoundary(
          key: rootKey,
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            locale: Locale(lang),
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            theme: cogniviaTheme(Brightness.light),
            home: GameLibraryScreen(
              openGame: (_) => const SizedBox(),
              initialSkill: SkillAxis.memory,
              recent: () async => [GameDefinition.memory, GameDefinition.logic],
              loadFavourites: () async => {GameDefinition.memory.id},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      // Enter a clean search query so search + skill filter + matching games are all visible
      final search = find.byType(TextField).first;
      await tester.enterText(search, lang == 'vi' ? 'Trí nhớ' : 'Memory');
      await tester.pumpAndSettle();
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      // Precache all thumbnail images before capture
      await tester.runAsync(() async {
        for (final el in find.byType(Image).evaluate()) {
          await precacheImage(
            (el.widget as Image).image,
            el,
          ).timeout(const Duration(seconds: 10), onTimeout: () {});
        }
      });
      await tester.pumpAndSettle();
      await _shot(tester, rootKey, '$lang-7-search');
      // Capture 4x highlight piece of the visible search field
      await _saveRect(
        tester,
        rootKey,
        search,
        '$lang-search-bar',
        radius: 16,
        pad: const EdgeInsets.all(10),
      );

      // Slide 8: PatternMatrixScreen round review with clear feedback + pinned Next round button
      final store = MemorySqlStore(NativeDatabase.memory());
      addTearDown(store.close);
      final copy = lookupAppLocalizations(Locale(lang));
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpWidget(
        RepaintBoundary(
          key: rootKey,
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            locale: Locale(lang),
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            theme: cogniviaTheme(Brightness.light),
            home: PatternMatrixScreen(initialSeed: 15, store: store),
          ),
        ),
      );
      await tester.pumpAndSettle();
      // Start scored run and answer round 1 correctly to show feedback + pinned Next round button
      await tester.tap(find.text(copy.patternStart));
      await tester.pumpAndSettle();
      final run = PatternRun(seed: 15, tier: PatternTier.starter);
      final correctIdx = run.puzzle.answerIndex;
      await tester.ensureVisible(
        find.byKey(ValueKey('pattern-option-$correctIdx')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(ValueKey('pattern-option-$correctIdx')));
      await tester.pumpAndSettle();
      await _shot(tester, rootKey, '$lang-8-review');

      // Capture 4x highlight piece of the pinned RoundReviewAction button bar
      final reviewBtn = find.byType(RoundReviewAction);
      if (reviewBtn.evaluate().isNotEmpty) {
        await _saveRect(
          tester,
          rootKey,
          reviewBtn.first,
          '$lang-next-round',
          radius: 18,
          pad: const EdgeInsets.all(6),
        );
      }
    });
  }
}
