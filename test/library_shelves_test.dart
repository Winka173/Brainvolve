import 'package:cognivia/features/library/game_library_screen.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/l10n/game_copy.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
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
    expect(tile, findsOneWidget);
    expect(find.text(copy.libraryNew), findsNothing);
  });
}
