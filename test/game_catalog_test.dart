import 'dart:convert';
import 'dart:io';

import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/features/library/game_library_screen.dart';
import 'package:cognivia/features/training/daily_training.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('catalog, audit and backup scopes agree for all playable games', () {
    final manifest =
        jsonDecode(File('docs/task_manifest.json').readAsStringSync())
            as Map<String, dynamic>;
    final verified = manifest['verifiedGames'] as List<dynamic>;
    final ids = verified
        .map((entry) => (entry as Map<String, dynamic>)['id'] as String)
        .toSet();
    expect(GameDefinition.byId.keys, unorderedEquals(ids));
    expect(GameDefinition.values.length, ids.length);
    expect(
      GameDefinition.values.map((game) => game.id),
      unorderedEquals(ProgressBackup.supportedGames),
    );
    expect(
      GameDefinition.values.every((game) => game.access == GameAccess.free),
      isTrue,
    );
    expect(
      DailyTrainingPlan.availableGames,
      unorderedEquals(
        GameDefinition.values.where(
          (game) => game.supports(GameMode.dailyTraining),
        ),
      ),
    );
  });

  testWidgets(
    'filters reflect actual untimed scoring and practice capability',
    (tester) async {
      await _open(tester, const Locale('en'));
      expect(find.text('Reaction Tap'), findsOneWidget);
      await tester.tap(find.text('Untimed scoring'));
      await tester.pumpAndSettle();
      expect(find.text('Reaction Tap'), findsNothing);
      expect(find.text('Dual Task'), findsOneWidget);
      await tester.tap(find.text('Practice available'));
      await tester.pumpAndSettle();
      expect(find.text('Logic Grid'), findsOneWidget);
      expect(find.text('Memory Grid'), findsOneWidget);
    },
  );

  testWidgets(
    'Vietnamese search folds diacritics and opens the selected game at large text',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 790));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      const locale = Locale('vi');
      final copy = lookupAppLocalizations(locale);
      await _open(tester, locale);
      await tester.enterText(find.byType(TextField), 'ma tran');
      await tester.pumpAndSettle();
      expect(find.text(copy.patternTitle), findsOneWidget);
      expect(find.text(copy.dualTitle), findsNothing);
      await tester.tap(find.text(copy.patternTitle));
      await tester.pumpAndSettle();
      expect(find.text(GameDefinition.matrix.id), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}

Future<void> _open(WidgetTester tester, Locale locale) async {
  await tester.pumpWidget(
    MaterialApp(
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: GameLibraryScreen(
        openGame: (game) => Scaffold(body: Text(game.id)),
      ),
    ),
  );
  await tester.pumpAndSettle();
}
