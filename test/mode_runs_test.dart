import 'dart:io';

import 'package:cognivia/core/storage/game_history.dart';
import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/features/challenge/daily_challenge.dart';
import 'package:cognivia/features/modes/local_duel_screen.dart';
import 'package:cognivia/features/modes/playlist_mode.dart';
import 'package:cognivia/features/modes/playlist_screen.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/l10n/game_copy.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('mode runs save, replace and clear per mode', () async {
    final store = MemorySqlStore(NativeDatabase.memory());
    addTearDown(store.close);
    expect(await store.loadModeRun(GameMode.localDuel), isNull);
    await store.saveModeRun(GameMode.localDuel, {'game': 'MAT01', 'seed': 4});
    await store.saveModeRun(GameMode.endless, {'game': 'LOG01'});
    await store.saveModeRun(GameMode.localDuel, {'game': 'MAT01', 'seed': 5});
    expect(await store.loadModeRun(GameMode.localDuel), {
      'game': 'MAT01',
      'seed': 5,
    });
    await store.clearModeRun(GameMode.localDuel);
    expect(await store.loadModeRun(GameMode.localDuel), isNull);
    expect(await store.loadModeRun(GameMode.endless), {'game': 'LOG01'});
  });

  test('a version 14 database gains the mode run table on upgrade', () async {
    final folder = await Directory.systemTemp.createTemp('mode-runs');
    addTearDown(() => folder.delete(recursive: true));
    final file = File('${folder.path}/progress.sqlite');
    var store = MemorySqlStore(NativeDatabase(file));
    await store.saveModeRun(GameMode.endless, {'game': 'LOG01'});
    await store.close();
    // Reopen as a version 14 database without the table.
    store = MemorySqlStore(
      NativeDatabase(
        file,
        setup: (database) {
          if (database.userVersion == 15) {
            database.execute('DROP TABLE mode_runs');
            database.execute('PRAGMA user_version = 14');
          }
        },
      ),
    );
    addTearDown(store.close);
    expect(await store.loadModeRun(GameMode.endless), isNull);
    await store.saveModeRun(GameMode.endless, {'game': 'LOG02'});
    expect(await store.loadModeRun(GameMode.endless), {'game': 'LOG02'});
  });

  testWidgets('a saved plan resumes with its games and seeds', (tester) async {
    final copy = lookupAppLocalizations(const Locale('en'));
    final store = _Store();
    store.runs[GameMode.deepTraining] = {
      'version': 2,
      'seed': 99,
      'startedMs': DateTime(2026, 12, 12).millisecondsSinceEpoch,
    };
    final plan = PlaylistPlan.build(GameMode.deepTraining, 99);
    int? opened;
    await tester.binding.setSurfaceSize(const Size(400, 1400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: PlaylistScreen(
          mode: GameMode.deepTraining,
          store: store,
          openGame: (game, {seed}) {
            opened = seed;
            return const Scaffold(body: Text('game'));
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    final first = plan.steps.first;
    await tester.tap(find.text(copy.playlistPlay(first.game.title(copy))));
    await tester.pumpAndSettle();
    expect(opened, first.seed);
    expect(store.runs[GameMode.deepTraining]?['seed'], 99);
  });

  testWidgets('a saved duel is offered for resuming', (tester) async {
    final copy = lookupAppLocalizations(const Locale('en'));
    final store = _Store();
    store.runs[GameMode.localDuel] = {
      'game': GameDefinition.addition.id,
      'seed': 321,
      'startedMs': DateTime(2026, 12, 12).millisecondsSinceEpoch,
    };
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: LocalDuelSetupScreen(
          store: store,
          openGame: (game, {seed}) => const SizedBox(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.text(copy.duelResume(GameDefinition.addition.title(copy))),
    );
    await tester.pumpAndSettle();
    expect(find.text(copy.challengeSeed(321)), findsOneWidget);
  });
}

class _Store implements DailyChallengeStore {
  final runs = <GameMode, Map<String, Object?>>{};

  @override
  Future<Map<String, Object?>?> loadModeRun(GameMode mode) async => runs[mode];

  @override
  Future<void> saveModeRun(GameMode mode, Map<String, Object?> state) async =>
      runs[mode] = state;

  @override
  Future<void> clearModeRun(GameMode mode) async => runs.remove(mode);

  @override
  Future<int?> unfinishedSeed(GameDefinition game) async => null;

  @override
  Future<void> discardUnfinished(GameDefinition game) async {}

  @override
  Future<HistoryEntry?> bestChallengeResult(
    GameDefinition game,
    int seed,
  ) async => null;

  @override
  Future<List<HistoryEntry>> seededResultsSince(
    GameDefinition game,
    int seed,
    DateTime since,
  ) async => const [];
}
