// Writes frames of the app's moments for looking at:
//   $env:SHOTS_DIR='<dir>'; flutter test --no-pub tool/motion_frames_test.dart
// ONLY=turn,garden narrows it down.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:cognivia/app/skill_carousel.dart';
import 'package:cognivia/core/design/bv_kit.dart';
import 'package:cognivia/core/design/candy_pieces.dart';
import 'package:cognivia/core/design/cognivia_theme.dart';
import 'package:cognivia/core/design/finite_motion.dart';
import 'package:cognivia/core/design/tile_over.dart';
import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/features/garden/garden_art.dart';
import 'package:cognivia/features/garden/garden_layout.dart';
import 'package:cognivia/features/garden/garden_screen.dart';
import 'package:cognivia/features/purchases/paywall_screen.dart';
import 'package:cognivia/features/purchases/premium_access.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

final _out = Platform.environment['SHOTS_DIR'];
final _only = Platform.environment['ONLY']?.split(',');
final _whole = GlobalKey();
bool _skip(String name) => _out == null || !(_only?.contains(name) ?? true);

Future<void> _fonts() async {
  Future<void> load(String family, List<String> files) async {
    final loader = FontLoader(family);
    for (final f in files) {
      if (File(f).existsSync()) {
        loader.addFont(
          File(f).readAsBytes().then((b) => ByteData.view(b.buffer)),
        );
      }
    }
    await loader.load();
  }

  await load('Be Vietnam Pro', [
    for (final w in ['Regular', 'Medium', 'SemiBold', 'Bold', 'ExtraBold'])
      'assets/fonts/BeVietnamPro-$w.ttf',
  ]);
  final cache = File(
    Platform.resolvedExecutable,
  ).parent.parent.parent.parent.path;
  await load('MaterialIcons', [
    '$cache/material_fonts/materialicons-regular.otf',
  ]);
}

class _NoStore implements PurchaseGateway, EntitlementCache {
  @override
  dynamic noSuchMethod(Invocation i) => throw UnimplementedError();
}

Widget _app(
  Widget home, {
  Brightness mode = Brightness.light,
  Locale locale = const Locale('en'),
}) => RepaintBoundary(
  key: _whole,
  child: MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: cogniviaTheme(mode),
    themeAnimationDuration: Duration.zero,
    locale: locale,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    builder: (context, child) => TileOver(look: mode, child: child!),
    home: BvBackdrop(child: home),
  ),
);

Future<void> _shot(WidgetTester tester, String name) async {
  final box =
      _whole.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await tester.runAsync(() async {
    final image = await box.toImage();
    final png = await image.toByteData(format: ui.ImageByteFormat.png);
    File('$_out/$name.png')
      ..createSync(recursive: true)
      ..writeAsBytesSync(png!.buffer.asUint8List());
    image.dispose();
  });
}

Future<void> _load(WidgetTester tester, [int rounds = 12]) async {
  for (var i = 0; i < rounds; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 30)),
    );
    await tester.pump();
  }
}

Future<void> _size(WidgetTester tester, Size size) async {
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = size;
  addTearDown(tester.view.reset);
  await tester.runAsync(() async {
    await _fonts();
    await CandyPieces.warm();
  });
}

Widget _home() => Scaffold(
  body: SafeArea(
    child: ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Text(
          'Good evening',
          style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 30),
        SkillCarousel(openSkill: (_) {}),
        const SizedBox(height: 40),
        for (final word in ['Today', 'Streak', 'Library'])
          Card(child: ListTile(title: Text(word))),
        FilledButton(onPressed: () {}, child: const Text('Start')),
      ],
    ),
  ),
);

void main() {
  testWidgets('turn', skip: _skip('turn'), (tester) async {
    await _size(tester, const Size(390, 844));
    await tester.pumpWidget(_app(_home()));
    await _load(tester);
    await _shot(tester, 'turn/00');
    await tester.tapAt(const Offset(300, 500));
    await tester.pumpWidget(_app(_home(), mode: Brightness.dark));
    for (var i = 1; i <= 10; i++) {
      await tester.pump(const Duration(milliseconds: 80));
      await _shot(tester, 'turn/${'$i'.padLeft(2, '0')}');
    }
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('skills', skip: _skip('skills'), (tester) async {
    await _size(tester, const Size(390, 844));
    await tester.pumpWidget(_app(_home()));
    await _load(tester);
    final hand = await tester.startGesture(const Offset(330, 200));
    for (var i = 0; i < 5; i++) {
      await hand.moveBy(const Offset(-50, 0));
      await tester.pump(const Duration(milliseconds: 16));
      await _shot(tester, 'skills/$i');
    }
    await hand.up();
    await tester.pump(const Duration(seconds: 9));
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('garden', skip: _skip('garden'), (tester) async {
    await _size(tester, const Size(390, 1240));
    final store = MemorySqlStore(NativeDatabase.memory());
    addTearDown(store.close);
    await tester.pumpWidget(_app(GardenScreen(store: store)));
    await tester.pumpAndSettle();
    await _load(tester);
    await _shot(tester, 'garden/00-empty');
    await tester.tap(find.text('Fern · 2 available'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('garden-plot-8')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Place here'));
    await tester.tap(find.text('Place here'));
    await tester.pump();
    await tester.pump();
    for (var i = 1; i <= 7; i++) {
      await tester.pump(const Duration(milliseconds: 90));
      await _shot(tester, 'garden/1$i-sprout');
    }
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('garden-plot-8')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Put away'));
    await tester.tap(find.text('Put away'));
    await tester.pump();
    await tester.pump();
    for (var i = 1; i <= 8; i++) {
      await tester.pump(const Duration(milliseconds: 90));
      await _shot(tester, 'garden/2$i-back');
    }
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('pieces', skip: _skip('pieces'), (tester) async {
    await _size(tester, const Size(390, 500));
    await tester.pumpWidget(
      _app(
        Scaffold(
          body: Center(
            child: SizedBox(
              width: 243,
              child: GridView.count(
                crossAxisCount: 4,
                crossAxisSpacing: GardenArt.gap,
                mainAxisSpacing: GardenArt.gap,
                shrinkWrap: true,
                children: [
                  for (final art in const [
                    GardenArt(decor: GardenDecor.pond, half: 0),
                    GardenArt(decor: GardenDecor.pond, half: 1),
                    GardenArt(decor: GardenDecor.fern),
                    GardenArt(decor: GardenDecor.stone),
                    GardenArt(decor: GardenDecor.pond, half: 0, turned: true),
                    GardenArt(decor: GardenDecor.flowers),
                    GardenArt(decor: GardenDecor.fern, growth: .5),
                    GardenArt(decor: GardenDecor.pond),
                    GardenArt(decor: GardenDecor.pond, half: 1, turned: true),
                  ])
                    ColoredBox(color: const Color(0xffdce8cd), child: art),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await _load(tester);
    await _shot(tester, 'pieces/garden');
    await tester.pumpWidget(
      _app(
        const Scaffold(
          body: Center(
            child: CelebrationBurst(
              child: Card(child: SizedBox(width: 260, height: 120)),
            ),
          ),
        ),
      ),
    );
    for (var i = 1; i <= 6; i++) {
      await tester.pump(const Duration(milliseconds: 180));
      await _shot(tester, 'pieces/confetti$i');
    }
    await tester.pumpAndSettle();
    await tester.pumpWidget(
      _app(
        const Scaffold(
          body: Center(
            child: ArrivingArt(child: BrandArt('empty/history', size: 150)),
          ),
        ),
      ),
    );
    await _load(tester);
    for (var i = 1; i <= 6; i++) {
      await tester.pump(const Duration(milliseconds: 110));
      await _shot(tester, 'pieces/empty$i');
    }
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('premium', skip: _skip('premium'), (tester) async {
    await _size(tester, const Size(390, 844));
    await tester.pumpWidget(
      _app(
        PaywallScreen(
          access: PremiumAccess(gateway: _NoStore(), cache: _NoStore()),
        ),
      ),
    );
    await _load(tester);
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 220));
      await _shot(tester, 'premium/${'$i'.padLeft(2, '0')}');
    }
    await tester.pump(const Duration(seconds: 9));
    await _load(tester);
    await _shot(tester, 'premium/99-rest');
    await tester.pumpWidget(const SizedBox());
  });
}
