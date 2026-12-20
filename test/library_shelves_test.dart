import 'package:cognivia/core/design/cognivia_theme.dart';
import 'package:cognivia/features/library/game_library_screen.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/l10n/game_copy.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('three complete game cards fit on a 360×800 phone at 200%', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.runAsync(() async {
      final fonts = FontLoader('Be Vietnam Pro');
      for (final weight in [
        'Regular',
        'Medium',
        'SemiBold',
        'Bold',
        'ExtraBold',
      ]) {
        fonts.addFont(rootBundle.load('assets/fonts/BeVietnamPro-$weight.ttf'));
      }
      await fonts.load();
    });
    final copy = lookupAppLocalizations(const Locale('en'));
    await tester.pumpWidget(
      MaterialApp(
        theme: cogniviaTheme(Brightness.light),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(2)),
          child: child!,
        ),
        home: Scaffold(
          bottomNavigationBar: const SizedBox(height: 80),
          body: GameLibraryScreen(
            recent: () async => [],
            openGame: (_) => const SizedBox(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final visibleList = tester.getRect(find.byType(ListView).first);
    final firstGames = GameDefinition.values
        .where((game) => game.access == GameAccess.free)
        .take(3);
    for (final game in firstGames) {
      final card = find.ancestor(
        of: find.text(game.title(copy)),
        matching: find.byType(InkWell),
      );
      expect(card, findsOneWidget);
      final bounds = tester.getRect(card);
      expect(bounds.top, greaterThanOrEqualTo(visibleList.top));
      expect(bounds.bottom, lessThanOrEqualTo(visibleList.bottom));
    }
  });

  testWidgets('Vietnamese filters scroll in one row at 200%', (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    const locale = Locale('vi');
    final copy = lookupAppLocalizations(locale);
    await tester.pumpWidget(
      MaterialApp(
        locale: locale,
        theme: cogniviaTheme(Brightness.light),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          bottomNavigationBar: const SizedBox(height: 80),
          body: GameLibraryScreen(openGame: (_) => const SizedBox()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final skill = find.widgetWithText(ActionChip, copy.gameSkillFilter);
    final untimed = find.widgetWithText(FilterChip, copy.gameUntimedFilter);
    final practice = find.widgetWithText(FilterChip, copy.gamePracticeFilter);
    final filters = find.ancestor(
      of: skill,
      matching: find.byWidgetPredicate(
        (widget) =>
            widget is Scrollable && widget.axisDirection == AxisDirection.right,
      ),
    );
    expect(filters, findsOneWidget);
    expect(tester.getCenter(untimed).dy, tester.getCenter(skill).dy);
    expect(tester.getCenter(practice).dy, tester.getCenter(skill).dy);
    expect(
      tester.getSize(untimed).width,
      lessThanOrEqualTo(tester.getSize(filters).width),
    );

    final firstGame = find.text(GameDefinition.memory.title(copy));
    expect(firstGame.hitTestable(), findsOneWidget);
    expect(tester.getTopLeft(firstGame).dy, lessThan(320));

    await tester.drag(filters, const Offset(-600, 0));
    await tester.pumpAndSettle();
    expect(practice.hitTestable(), findsOneWidget);
    await tester.tap(practice);
    await tester.pumpAndSettle();
    expect(tester.widget<FilterChip>(practice).selected, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Games search stays visible at 200% and filters localized titles and skills',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(360, 740));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      const locale = Locale('vi');
      final copy = lookupAppLocalizations(locale);
      await tester.pumpWidget(
        MaterialApp(
          locale: locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: GameLibraryScreen(openGame: (_) => const SizedBox()),
        ),
      );
      await tester.pumpAndSettle();
      final search = find.byType(TextField).hitTestable();
      expect(search, findsOneWidget);
      expect(
        tester.widget<TextField>(search).decoration!.labelText,
        copy.gameSearch,
      );
      await tester.drag(find.byType(ListView).first, const Offset(0, -500));
      await tester.pumpAndSettle();
      expect(search, findsOneWidget);

      final game = GameDefinition.addition;
      for (final query in [game.title(copy), game.primary.label(copy)]) {
        await tester.enterText(search, query);
        await tester.pumpAndSettle();
        expect(find.text(copy.gameSearchEmpty), findsNothing);
        expect(find.text(GameDefinition.memory.title(copy)), findsNothing);
        expect(find.text(game.title(copy)), findsWidgets);
      }
    },
  );

  testWidgets('favourites and recents appear and long-press saves', (
    tester,
  ) async {
    final copy = lookupAppLocalizations(const Locale('en'));
    Set<String>? saved;
    await tester.binding.setSurfaceSize(const Size(900, 4000));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: GameLibraryScreen(
          openGame: (_) => const SizedBox(),
          recent: () async => [GameDefinition.logic],
          loadFavourites: () async => {GameDefinition.memory.id},
          saveFavourites: (ids) async => saved = ids,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text(copy.libraryFavourites), findsOneWidget);
    expect(find.text(copy.libraryRecent), findsOneWidget);
    expect(find.text(copy.libraryNew), findsWidgets);
    final card = find.text(GameDefinition.color.title(copy)).last;
    await tester.longPress(card);
    await tester.pumpAndSettle();
    expect(saved, {GameDefinition.memory.id, GameDefinition.color.id});
    expect(
      find.text(copy.libraryFavouriteAdded(GameDefinition.color.title(copy))),
      findsOneWidget,
    );
  });

  testWidgets('New only marks unplayed games and refreshes after returning', (
    tester,
  ) async {
    final copy = lookupAppLocalizations(const Locale('en'));
    const played = GameDefinition.logic;
    const unplayed = GameDefinition.addition;
    final history = [played];
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: GameLibraryScreen(
          recent: () async => List.of(history),
          openGame: (game) => Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () {
                  history.insert(0, game);
                  Navigator.pop(context);
                },
                child: const Text('Finish game'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    Future<void> search(GameDefinition game) async {
      await tester.enterText(find.byType(TextField), game.id);
      await tester.pumpAndSettle();
    }

    await search(played);
    expect(find.text(played.title(copy)), findsOneWidget);
    expect(find.text(copy.libraryNew), findsNothing);

    await search(unplayed);
    expect(find.text(copy.libraryNew), findsOneWidget);
    final tile = find.text(unplayed.title(copy));
    await tester.ensureVisible(tile);
    await tester.tap(tile);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Finish game'));
    await tester.pumpAndSettle();
    // Coming back clears the old search and leaves no keyboard focus.
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      '',
    );
    await search(unplayed);
    expect(tile, findsOneWidget);
    expect(find.text(copy.libraryNew), findsNothing);
  });
}
