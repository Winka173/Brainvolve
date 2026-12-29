import 'package:cognivia/app/skill_carousel.dart';
import 'package:cognivia/core/design/bv_kit.dart';
import 'package:cognivia/core/design/candy_pieces.dart';
import 'package:cognivia/core/design/finite_motion.dart';
import 'package:cognivia/core/design/game_thumbnail.dart';
import 'package:cognivia/core/design/motion.dart';
import 'package:cognivia/core/design/tile_over.dart';
import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/features/garden/garden_art.dart';
import 'package:cognivia/features/garden/garden_layout.dart';
import 'package:cognivia/features/garden/garden_screen.dart';
import 'package:cognivia/features/purchases/paywall_screen.dart';
import 'package:cognivia/features/purchases/premium_access.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _app(
  Widget home, {
  bool still = false,
  Object look = 0,
  Locale? locale,
}) => MaterialApp(
  locale: locale,
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(context).copyWith(disableAnimations: still),
    child: TileOver(look: look, child: child!),
  ),
  home: Scaffold(body: home),
);

class _NoStore implements PurchaseGateway, EntitlementCache {
  @override
  dynamic noSuchMethod(Invocation i) => throw UnimplementedError();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  // Read on the real clock, once, before any page asks for them.
  setUpAll(CandyPieces.warm);
  tearDown(() => effectsLevel.value = EffectsLevel.full);

  group('a change of theme', () {
    TileOverState state(WidgetTester tester) =>
        tester.state<TileOverState>(find.byType(TileOver));

    testWidgets('turns the old look over; the page can be used meanwhile', (
      tester,
    ) async {
      await tester.pumpWidget(_app(const Text('home')));
      await tester.pumpAndSettle();
      expect(state(tester).turning, isFalse);
      await tester.pumpWidget(_app(const Text('home'), look: 1));
      expect(state(tester).turning, isTrue);
      expect(find.text('home').hitTestable(), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 400));
      expect(tester.takeException(), isNull);
      // Changed again halfway: it starts over from what is there.
      await tester.pumpWidget(_app(const Text('home'), look: 0));
      expect(state(tester).turning, isTrue);
      await tester.pumpAndSettle();
      expect(state(tester).turning, isFalse);
    });

    testWidgets('is simply there with reduced motion or lighter effects', (
      tester,
    ) async {
      await tester.pumpWidget(_app(const Text('home'), still: true));
      await tester.pumpWidget(_app(const Text('home'), look: 1, still: true));
      expect(state(tester).turning, isFalse);
      effectsLevel.value = EffectsLevel.light;
      await tester.pumpWidget(_app(const Text('home'), look: 1));
      await tester.pumpWidget(_app(const Text('home'), look: 2));
      expect(state(tester).turning, isFalse);
    });
  });

  group('the garden', () {
    test('has a painting for everything', () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      for (final file in [
        'fern',
        'stone',
        'flowers',
        'pond_wide',
        'pond_tall',
      ]) {
        final art = await rootBundle.load('assets/art/garden/$file.webp');
        expect(art.lengthInBytes, isPositive);
      }
    });

    testWidgets('a pond lies whole over its two plots', (tester) async {
      for (final turned in [false, true]) {
        await tester.pumpWidget(
          _app(
            Center(
              child: Flex(
                direction: turned ? Axis.vertical : Axis.horizontal,
                mainAxisSize: MainAxisSize.min,
                spacing: GardenArt.gap,
                children: [
                  for (final half in [0, 1])
                    SizedBox.square(
                      dimension: 60,
                      child: GardenArt(
                        decor: GardenDecor.pond,
                        half: half,
                        turned: turned,
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
        // Both plots show the same picture in the same place.
        final pictures = find.byType(Image);
        expect(pictures, findsNWidgets(2));
        expect(
          tester.getRect(pictures.first),
          tester.getRect(pictures.last),
          reason: 'turned: $turned',
        );
      }
    });

    testWidgets('a thing put away flies back to the shelf', (tester) async {
      final store = MemorySqlStore(NativeDatabase.memory());
      addTearDown(store.close);
      await tester.binding.setSurfaceSize(const Size(700, 1300));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(_app(GardenScreen(store: store)));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Fern · 2 available'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('garden-plot-0')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Place here'));
      await tester.tap(find.text('Place here'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('garden-plot-0')));
      await tester.pumpAndSettle();
      final resting = find.byType(GardenArt).evaluate().length;
      await tester.ensureVisible(find.text('Put away'));
      await tester.tap(find.text('Put away'));
      await tester.pump();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      // Off its plot and the list, in the air.
      expect(find.byType(GardenArt).evaluate().length, resting - 1);
      await tester.pumpAndSettle();
      expect(find.byType(GardenArt).evaluate().length, resting - 2);
      expect((await store.openGarden()).layout.placements, isEmpty);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  });

  testWidgets(
    'the skill in the middle is the large one, both ways of reading',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 700));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      for (final locale in const [Locale('en'), Locale('ar')]) {
        SkillAxis? opened;
        await tester.pumpWidget(
          _app(SkillCarousel(openSkill: (s) => opened = s), locale: locale),
        );
        await tester.pumpAndSettle();
        final way = locale.languageCode == 'ar' ? 1.0 : -1.0;
        await tester.drag(find.byType(ListView), Offset(way * 260, 0));
        await tester.pumpAndSettle();
        expect(find.byType(Breathe), findsOneWidget);
        final middle = tester.getCenter(find.byType(Breathe)).dx;
        expect(middle, inInclusiveRange(195 - 75, 195 + 75));
        await tester.tapAt(tester.getCenter(find.byType(Breathe)));
        expect(opened, isNotNull);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
      }
    },
  );

  testWidgets('the chest shows premium games, then rests', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    for (final still in [false, true]) {
      await tester.pumpWidget(
        _app(
          PaywallScreen(
            access: PremiumAccess(gateway: _NoStore(), cache: _NoStore()),
          ),
          still: still,
        ),
      );
      await tester.pumpAndSettle();
      for (final card in tester.widgetList<GameThumbnail>(
        find.byType(GameThumbnail),
      )) {
        expect(card.game.access, GameAccess.premium);
      }
      expect(tester.hasRunningAnimations, isFalse);
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('an empty page rests within a second', (tester) async {
    expect(CandyPieces.ready, isTrue);
    await tester.pumpWidget(
      _app(const ArrivingArt(child: BrandArt('empty/history', size: 150))),
    );
    await tester.pump(const Duration(milliseconds: 400));
    expect(tester.hasRunningAnimations, isTrue);
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump();
    expect(tester.hasRunningAnimations, isFalse);
  });
}
