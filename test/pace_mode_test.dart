import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/features/modes/pace_mode_screen.dart';
import 'package:cognivia/games/attention/color_conflict_screen.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/l10n/game_copy.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Zen and Time Attack list the compatible free games', () {
    final zen = PaceModeScreen.gamesFor(GameMode.zen);
    final attack = PaceModeScreen.gamesFor(GameMode.timeAttack);
    expect(zen, hasLength(24));
    expect(zen, isNot(contains(GameDefinition.reaction)));
    expect(attack, [
      GameDefinition.color,
      GameDefinition.reaction,
      GameDefinition.dual,
    ]);
  });

  for (final mode in [GameMode.zen, GameMode.timeAttack]) {
    testWidgets(
      '${mode.name} opens games with its pace in Vietnamese at 200%',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(320, 1000));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        const locale = Locale('vi');
        final copy = lookupAppLocalizations(locale);
        bool? openedTimed;
        GameDefinition? opened;
        await tester.pumpWidget(
          MaterialApp(
            locale: locale,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            theme: ThemeData.dark(),
            home: PaceModeScreen(
              mode: mode,
              openGame: (game, {bool? timed}) {
                opened = game;
                openedTimed = timed;
                return const Scaffold(body: Text('game'));
              },
            ),
          ),
        );
        final title = find.text(GameDefinition.color.title(copy));
        await tester.scrollUntilVisible(title, 200);
        await tester.ensureVisible(title);
        await tester.pumpAndSettle();
        await tester.tap(title);
        await tester.pumpAndSettle();
        expect(opened, GameDefinition.color);
        expect(openedTimed, mode == GameMode.timeAttack);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('Color Conflict starts on the timed pace for Time Attack', (
    tester,
  ) async {
    final store = MemorySqlStore(NativeDatabase.memory());
    addTearDown(store.close);
    final copy = lookupAppLocalizations(const Locale('en'));
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: ColorConflictScreen(
          initialSeed: 81,
          store: store,
          initialTimed: true,
        ),
      ),
    );
    await tester.pumpAndSettle();
    final toggle = tester.widget<SwitchListTile>(
      find.widgetWithText(SwitchListTile, copy.colorTimed),
    );
    expect(toggle.value, isTrue);
    expect(find.text(copy.colorUntimedHelp), findsNothing);
  });
}
