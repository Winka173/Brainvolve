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
}
