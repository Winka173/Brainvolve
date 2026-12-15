import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/patterns/drum_beat_rules.dart';
import 'package:cognivia/games/patterns/drum_beat_screen.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('offsets round-trip in 10 ms steps and score by closeness', () {
    for (var ms = -250; ms <= 250; ms += 10) {
      final a = DrumBeatRun.offsetAction(ms);
      expect(a.length, 1);
      expect(DrumBeatRun.offsetOf(a), ms);
      expect(a, isNot(DrumBeatRun.missAction));
      expect(a, isNot(DrumBeatRun.advanceAction));
    }
    expect(DrumBeatRun.offsetOf(DrumBeatRun.offsetAction(999)), 250);
    expect(DrumBeatRun.accuracy(0), 1);
    expect(DrumBeatRun.accuracy(-50), 1);
    expect(DrumBeatRun.accuracy(150), .5);
    expect(DrumBeatRun.accuracy(250), 0);
    expect(DrumBeatRun.accuracy(null), 0);
  });

  test('patterns start on step one with the tier note count', () {
    for (final tier in DrumBeatTier.values) {
      for (var seed = 1; seed <= 1000; seed++) {
        for (final p in DrumBeatDeck(seed: seed, tier: tier).patterns) {
          expect(p.notes.first, 0);
          expect(p.notes.toSet(), hasLength(tier.notes));
          expect(p.notes.every((s) => s >= 0 && s < 8), isTrue);
          expect([...p.notes]..sort(), p.notes);
        }
      }
    }
    final run = DrumBeatRun(DrumBeatDeck(seed: 2, tier: DrumBeatTier.starter));
    for (var r = 0; r < run.roundCount; r++) {
      for (var k = 0; k < run.pattern.notes.length; k++) {
        run.apply(
          k.isEven ? DrumBeatRun.offsetAction(0) : DrumBeatRun.missAction,
        );
      }
      if (!run.complete) run.apply(DrumBeatRun.advanceAction);
    }
    expect(run.points, 50);
  });

  test('snapshots restore and history scores', () async {
    final source = MemorySqlStore(NativeDatabase.memory());
    final target = MemorySqlStore(NativeDatabase.memory());
    addTearDown(source.close);
    addTearDown(target.close);
    var s = await source.startDrumBeat(seed: 4, tier: DrumBeatTier.starter);
    s = await source.saveDrumBeat(
      s,
      DrumBeatRun.offsetAction(20),
      activeMs: 10,
    );
    final backup = ProgressBackup.decode(
      (await source.exportProgress()).encode(),
    );
    expect(backup.version, 18);
    expect(backup.coversAllGames, isTrue);
    await target.restoreProgress(backup, RestoreMode.merge);
    final restored = (await target.activeDrumBeat())!;
    expect(restored.toRow(), s.toRow());
    s = restored;
    while (s.completedMs == null) {
      final run = s.replay();
      s = await target.saveDrumBeat(
        s,
        run.reviewing ? DrumBeatRun.advanceAction : DrumBeatRun.offsetAction(0),
        activeMs: s.activeMs + 5,
      );
    }
    expect(
      (await target.completedHistory(
        game: GameDefinition.drumBeat,
      )).entries.single.score,
      100,
    );
  });

  testWidgets('Vietnamese practice at 200% scores taps on the beat', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final store = MemorySqlStore(NativeDatabase.memory());
    addTearDown(store.close);
    await tester.binding.setSurfaceSize(const Size(320, 1400));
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
        home: DrumBeatScreen(initialSeed: 61, store: store),
      ),
    );
    await tester.pumpAndSettle();
    final start = find.text(copy.tutorial);
    await tester.ensureVisible(start);
    await tester.tap(start);
    await tester.pumpAndSettle();
    await tester.tap(find.text(copy.drumBeatStart));
    await tester.pump();
    // Practice: notes on steps 0, 2, 4, 6 at 600 ms, after a two-step lead.
    var elapsed = 0;
    for (final step in const [0, 2, 4, 6]) {
      final at = (2 + step) * 600;
      await tester.pump(Duration(milliseconds: at - elapsed));
      elapsed = at;
      await tester.tap(find.bySemanticsLabel(copy.drumBeatDrum));
      await tester.pump();
    }
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(find.text(copy.drumBeatAccuracy(100)), findsOneWidget);
    expect(tester.takeException(), isNull);
    semantics.dispose();
  });
}
