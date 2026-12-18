// Renders isolated high-res (4x) real Flutter UI highlight pieces for SX4
// store pictures — no pixel crops from screenshots, no changes under lib/.
//
//   $env:SHOTS_DIR='C:\Users\Winka\Projects\Handy-Suite\store-shots-sx\pieces\brainvolve'
//   flutter test --no-pub tool/sx_pieces_test.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:cognivia/core/design/bv_kit.dart';
import 'package:cognivia/core/design/cognivia_theme.dart';
import 'package:cognivia/core/design/game_thumbnail.dart';
import 'package:cognivia/core/design/skill_palette.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/l10n/game_copy.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

const double _ratio = 4.0;

Directory _outDir() =>
    Directory(Platform.environment['SHOTS_DIR'] ?? 'build/sx-pieces')
      ..createSync(recursive: true);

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

Future<void> _saveBoundary(
  WidgetTester tester,
  RenderRepaintBoundary render,
  String name,
) async {
  await tester.runAsync(() async {
    await Future<void>.delayed(const Duration(milliseconds: 50));
  });
  await tester.pump(const Duration(milliseconds: 16));
  await tester.runAsync(() async {
    final image = await render.toImage(pixelRatio: _ratio);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    File('${_outDir().path}/$name.png')
        .writeAsBytesSync(bytes!.buffer.asUint8List());
    image.dispose();
  });
}

Widget _cardShell({
  required Widget child,
  Color color = Colors.white,
  double radius = 26,
  EdgeInsets? padding,
}) =>
    Material(
      color: color,
      borderRadius: BorderRadius.circular(radius),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: padding ?? const EdgeInsets.all(18),
        child: child,
      ),
    );

Future<void> _pumpPiece(
  WidgetTester tester,
  String lang,
  double logicalWidth,
  Widget Function(BuildContext context, AppLocalizations copy) builder,
  String name, {
  Brightness brightness = Brightness.light,
  List<String> artAssets = const [],
}) async {
  final pieceKey = GlobalKey();
  tester.view.physicalSize = Size(logicalWidth + 80, 1400);
  tester.view.devicePixelRatio = 1.0;
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      const FakeAccessibilityFeatures(disableAnimations: true);

  await tester.pumpWidget(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: cogniviaTheme(brightness),
      locale: Locale(lang),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: Material(
        type: MaterialType.transparency,
        child: Center(
          child: RepaintBoundary(
            key: pieceKey,
            child: SizedBox(
              width: logicalWidth,
              child: Builder(
                builder: (context) => builder(
                  context,
                  AppLocalizations.of(context),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );

  await tester.runAsync(() async {
    final ctx = pieceKey.currentContext!;
    for (final a in artAssets) {
      try {
        await precacheImage(AssetImage(a), ctx);
      } catch (_) {}
    }
  });
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 80));
  }
  expect(tester.takeException(), isNull, reason: name);

  final render =
      pieceKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await _saveBoundary(tester, render, name);
}

void main() {
  setUpAll(_loadFonts);

  for (final lang in ['en', 'vi']) {
    testWidgets('sx pieces $lang', (tester) async {
      addTearDown(tester.view.reset);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      final vi = lang == 'vi';

      // 1. Daily Workout Hero Card (Slide 1)
      await _pumpPiece(
        tester,
        lang,
        344,
        (context, copy) {
          final games = [
            GameDefinition.rotation,
            GameDefinition.dual,
            GameDefinition.addition,
          ];
          return Container(
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xff4f46e5), Color(0xff9333ea), Color(0xffdb2777)],
              ),
              borderRadius: BorderRadius.circular(28),
            ),
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            vi ? 'HÔM NAY' : 'TODAY',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.0,
                              color: Colors.white.withValues(alpha: .82),
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            copy.dailyTitle,
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                              height: 1.12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: .20),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: const Text(
                        '0/3',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    for (final (i, g) in games.indexed) ...[
                      if (i > 0) const SizedBox(width: 10),
                      Expanded(
                        child: AspectRatio(
                          aspectRatio: 1,
                          child: GameThumbnail(game: g, radius: 18),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 16),
                Container(
                  height: 46,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.play_arrow_rounded,
                        color: Color(0xff4338ca),
                        size: 22,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        copy.dailyTitle,
                        style: const TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w800,
                          color: Color(0xff4338ca),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
        '$lang-daily-hero',
        artAssets: [
          'assets/art/games/rotation.webp',
          'assets/art/games/dual.webp',
          'assets/art/games/addition.webp',
        ],
      );

      // 2. 185 Games / 10 Skills Showcase Grid (Slide 2)
      await _pumpPiece(
        tester,
        lang,
        344,
        (context, copy) {
          final tiles = [
            GameDefinition.memory,
            GameDefinition.sequence,
            GameDefinition.cardMatch,
            GameDefinition.logic,
          ];
          Widget tile(GameDefinition g) {
            final c = g.primary.colors(Brightness.light);
            return Container(
              decoration: BoxDecoration(
                color: c.tint,
                borderRadius: BorderRadius.circular(20),
              ),
              padding: const EdgeInsets.all(10),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AspectRatio(
                    aspectRatio: 1.28,
                    child: GameThumbnail(game: g, radius: 14),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    g.title(copy),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      color: c.ink,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Container(
                        width: 7,
                        height: 7,
                        decoration: BoxDecoration(
                          color: c.glow,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 5),
                      Expanded(
                        child: Text(
                          g.primary.label(copy),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: c.ink.withValues(alpha: .72),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          }

          return _cardShell(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      vi ? '185 trò chơi' : '185 games',
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: Color(0xff17181c),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xffe0e7ff),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        vi ? '10 kỹ năng' : '10 skills',
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: Color(0xff4338ca),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(child: tile(tiles[0])),
                    const SizedBox(width: 10),
                    Expanded(child: tile(tiles[1])),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(child: tile(tiles[2])),
                    const SizedBox(width: 10),
                    Expanded(child: tile(tiles[3])),
                  ],
                ),
              ],
            ),
          );
        },
        '$lang-skills-grid',
        artAssets: [
          'assets/art/games/memory.webp',
          'assets/art/games/sequence.webp',
          'assets/art/games/cardMatch.webp',
          'assets/art/games/logic.webp',
        ],
      );

      // 3. Memory Grid Tactile Board Card (Slide 3 on warm stone light ground)
      await _pumpPiece(
        tester,
        lang,
        336,
        (context, copy) {
          const active = {0, 1, 5, 6, 8};
          return _cardShell(
            color: const Color(0xff1a1d2e),
            radius: 28,
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      GameDefinition.memory.title(copy),
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: Color(0xffa5b4fc),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xff2c3152),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        vi ? 'Lượt 1/5' : 'Round 1 of 5',
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  vi ? 'Ghi nhớ các ô này' : 'Remember these tiles',
                  style: const TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 16),
                GridView.count(
                  crossAxisCount: 3,
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  children: [
                    for (var i = 0; i < 9; i++)
                      Container(
                        decoration: BoxDecoration(
                          color: active.contains(i)
                              ? const Color(0xff6366f1)
                              : const Color(0xff262a42),
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: active.contains(i)
                            ? const Center(
                                child: Icon(
                                  Icons.diamond_rounded,
                                  color: Colors.white,
                                  size: 28,
                                ),
                              )
                            : null,
                      ),
                  ],
                ),
              ],
            ),
          );
        },
        '$lang-memory-tile',
      );

      // 4. Daily Training 3-Game Plan Card (Slide 4)
      await _pumpPiece(
        tester,
        lang,
        344,
        (context, copy) {
          final plan = [
            (GameDefinition.rotation, true),
            (GameDefinition.dual, false),
            (GameDefinition.addition, false),
          ];
          return _cardShell(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  copy.dailyTitle,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: Color(0xff17181c),
                  ),
                ),
                const SizedBox(height: 10),
                for (final (i, item) in plan.indexed) ...[
                  if (i > 0) const SizedBox(height: 10),
                  Builder(
                    builder: (_) {
                      final g = item.$1;
                      final done = item.$2;
                      final c = g.primary.colors(Brightness.light);
                      return Container(
                        padding: const EdgeInsets.all(11),
                        decoration: BoxDecoration(
                          color: done ? const Color(0xffefece4) : c.tint,
                          borderRadius: BorderRadius.circular(22),
                        ),
                        child: Row(
                          children: [
                            SizedBox.square(
                              dimension: 58,
                              child: GameThumbnail(game: g, radius: 15),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    g.title(copy),
                                    style: TextStyle(
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.w800,
                                      color: done
                                          ? const Color(0xff4f5361)
                                          : c.ink,
                                    ),
                                  ),
                                  const SizedBox(height: 5),
                                  if (done)
                                    Row(
                                      children: [
                                        const Icon(
                                          Icons.check_circle_rounded,
                                          size: 16,
                                          color: Color(0xff16a34a),
                                        ),
                                        const SizedBox(width: 5),
                                        Text(
                                          copy.dailyCompleted,
                                          style: const TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w700,
                                            color: Color(0xff16a34a),
                                          ),
                                        ),
                                      ],
                                    )
                                  else
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 5,
                                      ),
                                      decoration: BoxDecoration(
                                        color: c.glow,
                                        borderRadius:
                                            BorderRadius.circular(999),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          const Icon(
                                            Icons.play_arrow_rounded,
                                            size: 15,
                                            color: Colors.white,
                                          ),
                                          const SizedBox(width: 3),
                                          Text(
                                            copy.dailyPlay,
                                            style: const TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w800,
                                              color: Colors.white,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ],
              ],
            ),
          );
        },
        '$lang-daily-cards',
        artAssets: [
          'assets/art/games/rotation.webp',
          'assets/art/games/dual.webp',
          'assets/art/games/addition.webp',
        ],
      );

      // 5. Play Modes Card (Slide 5)
      await _pumpPiece(
        tester,
        lang,
        348,
        (context, copy) {
          final modes = [
            (
              copy.zenTitle,
              copy.zenSummary,
              Icons.spa_rounded,
              SkillAxis.language.colors(Brightness.light).glow,
            ),
            (
              copy.timeAttackTitle,
              copy.timeAttackSummary,
              Icons.timer_rounded,
              SkillAxis.attention.colors(Brightness.light).glow,
            ),
            (
              copy.endlessTitle,
              copy.endlessSummary,
              Icons.all_inclusive_rounded,
              SkillAxis.speed.colors(Brightness.light).glow,
            ),
            (
              copy.marathonTitle,
              copy.marathonSummary,
              Icons.directions_run_rounded,
              SkillAxis.spatial.colors(Brightness.light).glow,
            ),
          ];
          return _cardShell(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  copy.modesTitle,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: Color(0xff17181c),
                  ),
                ),
                const SizedBox(height: 10),
                for (final (i, m) in modes.indexed) ...[
                  if (i > 0) const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xfff7f5f0),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: m.$4,
                            borderRadius: BorderRadius.circular(13),
                          ),
                          child: Icon(m.$3, color: Colors.white, size: 22),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                m.$1,
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xff17181c),
                                ),
                              ),
                              Text(
                                m.$2,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  color: Color(0xff4f5361),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Icon(
                          Icons.chevron_right_rounded,
                          color: Color(0xff8e93a2),
                          size: 20,
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          );
        },
        '$lang-modes-card',
      );

      // 6. Journey Level & Mind Garden Card (Slide 6)
      await _pumpPiece(
        tester,
        lang,
        344,
        (context, copy) => _cardShell(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: const Color(0xff4338ca),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Row(
                  children: [
                    SizedBox.square(
                      dimension: 84,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          CircularProgressIndicator(
                            value: 0.72,
                            strokeWidth: 8,
                            strokeCap: StrokeCap.round,
                            color: const Color(0xffffc800),
                            backgroundColor:
                                Colors.white.withValues(alpha: .22),
                          ),
                          Center(
                            child: BrandArt(levelMedal(5), size: 52),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            copy.journeyLevel(5),
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            copy.journeyProgress(180, 250),
                            style: TextStyle(
                              fontSize: 12.5,
                              color: Colors.white.withValues(alpha: .86),
                              height: 1.35,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xffffedd5),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: const Color(0xff22c55e),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.eco_rounded,
                        color: Colors.white,
                        size: 21,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        copy.gardenTitle,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: Color(0xff7c2d12),
                        ),
                      ),
                    ),
                    const Icon(
                      Icons.chevron_right_rounded,
                      color: Color(0xff7c2d12),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        '$lang-journey-card',
        artAssets: ['assets/art/brand/${levelMedal(5)}.png'],
      );
    });
  }
}
