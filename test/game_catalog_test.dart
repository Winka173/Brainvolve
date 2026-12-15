import 'dart:convert';
import 'dart:io';

import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/features/library/game_library_screen.dart';
import 'package:cognivia/features/training/daily_training.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:cognivia/l10n/game_copy.dart';
import 'package:cognivia/features/purchases/premium_access.dart';
import 'package:flutter/foundation.dart'
    show debugDefaultTargetPlatformOverride;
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
    final directive = File('COGNIVIA_MASTER_PROMPT.md').readAsStringSync();
    final entries = RegExp(
      r'^\| ([A-Z]{3}\d{2}) (.+?) \|',
      multiLine: true,
    ).allMatches(directive);
    final base = {
      for (final entry in entries) entry[1]!: entry[2]!.endsWith(' [F]'),
    };
    expect(base.length, 155);
    expect(base.values.where((free) => free).length, 25);
    // Owner-approved additions beyond the master prompt.
    final expansion = RegExp(
      r'^\| ([A-Z]{3}\d{2}) (.+?) \|',
      multiLine: true,
    ).allMatches(File('docs/CATALOG_EXPANSION.md').readAsStringSync());
    // Games the owner moved from free to premium in round 5.
    final moved = RegExp(r'^- ([A-Z]{3}\d{2}) ', multiLine: true)
        .allMatches(
          File(
            'docs/CATALOG_EXPANSION.md',
          ).readAsStringSync().split('## Moved to premium').last,
        )
        .map((m) => m[1]!)
        .toSet();
    for (final id in moved) {
      base[id] = false;
    }
    final required = {
      ...base,
      for (final entry in expansion) entry[1]!: entry[2]!.endsWith(' [F]'),
    };
    expect(required.length, GameDefinition.values.length);
    expect(required.values.where((free) => free).length, 25);
    expect(
      GameDefinition.values
          .where((game) => game.access == GameAccess.free)
          .map((game) => game.id),
      unorderedEquals(required.keys.where((id) => required[id]!)),
    );
    for (final game in GameDefinition.values) {
      expect(required.containsKey(game.id), isTrue);
      expect(required[game.id], game.access == GameAccess.free);
    }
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
    'mobile exposes a truthful lock and preserves the free catalog',
    (tester) => _onPlatform(TargetPlatform.android, () async {
      await _open(tester, const Locale('en'));
      // Any premium game except this week's free preview stays locked.
      final game = [
        GameDefinition.objectRecall,
        GameDefinition.colorRecall,
      ].firstWhere((g) => g != weeklyFreeGame(DateTime.now()));
      final copy = lookupAppLocalizations(const Locale('en'));
      final title = game.title(copy);
      await tester.enterText(find.byType(TextField), game.id);
      await tester.pumpAndSettle();
      expect(find.text('Premium · Locked'), findsOneWidget);
      await tester.tap(find.text(title));
      await tester.pumpAndSettle();
      expect(find.text(copy.gamePremiumUnavailable), findsOneWidget);
      await tester.tap(find.text('Back to games'));
      await tester.pumpAndSettle();
      expect(find.text(title), findsOneWidget);
    }),
  );

  testWidgets(
    'Windows edition keeps the premium entry outside the library',
    (tester) => _onPlatform(TargetPlatform.windows, () async {
      await _open(tester, const Locale('en'));
      await tester.enterText(find.byType(TextField), 'MEM04');
      await tester.pumpAndSettle();
      expect(find.text('Object Recall'), findsNothing);
      expect(find.text('Premium · Locked'), findsNothing);
    }),
  );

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

Future<void> _onPlatform(
  TargetPlatform platform,
  Future<void> Function() test,
) async {
  final previous = debugDefaultTargetPlatformOverride;
  debugDefaultTargetPlatformOverride = platform;
  try {
    await test();
  } finally {
    debugDefaultTargetPlatformOverride = previous;
  }
}

Future<void> _open(WidgetTester tester, Locale locale) async {
  // Rows are built lazily; a tall view keeps every card on screen.
  await tester.binding.setSurfaceSize(const Size(800, 20000));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    MaterialApp(
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: GameLibraryScreen(
        openGame: (game) => game.access == GameAccess.premium
            ? PremiumGameLockedScreen(game: game)
            : Scaffold(body: Text(game.id)),
      ),
    ),
  );
  await tester.pumpAndSettle();
}
