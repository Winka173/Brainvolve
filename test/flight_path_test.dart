import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/problem_solving/flight_path_rules.dart';
import 'package:cognivia/games/problem_solving/flight_path_screen.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Finds a winning action list by brute force (independent of the
/// generator's solver), for the current map of [run].
List<String>? _winning(FlightPathRun run) {
  final options = [
    FlightPathRun.waitAction,
    for (var i = 0; i < run.planes.length; i++) ...[
      FlightPathRun.turnAction(i, right: false),
      FlightPathRun.turnAction(i, right: true),
    ],
  ];
  List<String>? go(List<String> sofar) {
    final probe = FlightPathRun(run.deck);
    for (var r = 0; r < run.round; r++) {
      while (!probe.reviewing) {
        probe.apply(FlightPathRun.waitAction);
      }
      probe.apply(FlightPathRun.advanceAction);
    }
    for (final a in sofar) {
      if (!probe.apply(a)) return null;
    }
    if (probe.correct) return sofar;
    if (probe.reviewing) return null;
    for (final o in options) {
      final found = go([...sofar, o]);
      if (found != null) return found;
    }
    return null;
  }

  return go([]);
}

void main() {
  test('collisions, exits and landings follow the rules', () {
    final map = FlightPathDeck.practice().maps.single;
    var (planes, states) = flightTurn(map, map.planes, [PlaneState.flying]);
    expect(planes.single.cell, 11);
    for (var i = 0; i < 2; i++) {
      (planes, states) = flightTurn(map, planes, states);
    }
    expect(states.single, PlaneState.landed);
  });

  test('every generated map is winnable (independent search on samples)', () {
    for (final tier in FlightPathTier.values) {
      for (var seed = 1; seed <= 300; seed++) {
        for (final m in FlightPathDeck(seed: seed, tier: tier).maps) {
          expect(flightSolvable(m), isTrue, reason: '$tier $seed');
          expect(m.planes, hasLength(tier.planes));
        }
      }
      for (var seed = 1; seed <= 4; seed++) {
        final run = FlightPathRun(
          FlightPathDeck(seed: seed, tier: FlightPathTier.starter),
        );
        expect(_winning(run), isNotNull, reason: 'brute $seed');
      }
    }
  });

  test('snapshots restore and history scores', () async {
    final source = MemorySqlStore(NativeDatabase.memory());
    final target = MemorySqlStore(NativeDatabase.memory());
    addTearDown(source.close);
    addTearDown(target.close);
    var s = await source.startFlightPath(seed: 4, tier: FlightPathTier.starter);
    final backup = ProgressBackup.decode(
      (await source.exportProgress()).encode(),
    );
    expect(backup.version, 18);
    expect(backup.coversAllGames, isTrue);
    await target.restoreProgress(backup, RestoreMode.merge);
    final restored = (await target.activeFlightPath())!;
    expect(restored.toRow(), s.toRow());
    s = restored;
    while (s.completedMs == null) {
      final run = s.replay();
      if (run.reviewing) {
        s = await target.saveFlightPath(
          s,
          FlightPathRun.advanceAction,
          activeMs: s.activeMs,
        );
        continue;
      }
      for (final a in _winning(run)!) {
        s = await target.saveFlightPath(s, a, activeMs: s.activeMs + 2);
      }
    }
    expect(
      (await target.completedHistory(
        game: GameDefinition.flightPath,
      )).entries.single.score,
      100,
    );
  });

  testWidgets('Vietnamese practice at 200% lands the plane', (tester) async {
    final semantics = tester.ensureSemantics();
    final store = MemorySqlStore(NativeDatabase.memory());
    addTearDown(store.close);
    await tester.binding.setSurfaceSize(const Size(320, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    const locale = Locale('vi');
    final copy = lookupAppLocalizations(locale);
    await tester.pumpWidget(
      MaterialApp(
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: ThemeData.dark(),
        home: FlightPathScreen(initialSeed: 61, store: store),
      ),
    );
    await tester.pumpAndSettle();
    final start = find.text(copy.tutorial);
    await tester.ensureVisible(start);
    await tester.tap(start);
    await tester.pumpAndSettle();
    for (var i = 0; i < 3; i++) {
      final fly = find.text(copy.flightPathStraight);
      await tester.ensureVisible(fly);
      await tester.tap(fly);
      await tester.pumpAndSettle();
    }
    expect(find.text(copy.flightPathAllLanded), findsOneWidget);
    expect(tester.takeException(), isNull);
    semantics.dispose();
  });
}
