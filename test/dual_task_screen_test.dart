import 'package:cognivia/games/multitasking/dual_task_rules.dart';
import 'package:cognivia/games/multitasking/dual_task_screen.dart';
import 'package:cognivia/games/multitasking/dual_task_session.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('narrow Vietnamese practice supports text at 200 percent', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 780));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    const locale = Locale('vi');
    final copy = lookupAppLocalizations(locale);
    await _open(tester, _Store(), locale: locale);
    await _click(tester, copy.practice);
    expect(find.text(copy.dualSpatial), findsOneWidget);
    await tester.ensureVisible(find.text(copy.dualOdd));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('both choices are actionable and practice is unscored', (
    tester,
  ) async {
    final store = _Store();
    await _open(tester, store);
    await _click(tester, 'Practice');
    final sample = DualRun(seed: 42, tier: DualTier.starter, timed: false).cue;
    await _click(tester, sample.number.isOdd ? 'Odd' : 'Even');
    expect(find.text('Answer recorded'), findsOneWidget);
    await _click(
      tester,
      sample.target == sample.signal ? 'Same position' : 'Different positions',
    );
    expect(find.text('Correct'), findsNWidgets(2));
    await _click(tester, 'Done with practice');
    expect(store.active, isNull);
    expect(store.latest, isNull);
  });

  testWidgets('timed cues overlap and pause freezes the uncommitted pair', (
    tester,
  ) async {
    final store = _Store();
    var now = 0;
    await _open(tester, store, nowMs: () => now);
    await _click(tester, 'Timed cues');
    await _click(tester, 'Start dual task');
    final cue = store.active!.replay().cue;
    expect(find.text('Waiting for cue'), findsOneWidget);
    now = cue.leadMs;
    await tester.pump(Duration(milliseconds: cue.leadMs));
    await tester.pump();
    expect(find.text('Waiting for cue'), findsNothing);
    final spatial = cue.target == cue.signal
        ? 'Same position'
        : 'Different positions';
    final number = cue.number.isOdd ? 'Odd' : 'Even';
    await _click(tester, cue.lead == DualChannel.number ? number : spatial);
    expect(find.text('Answer recorded'), findsOneWidget);
    await tester.tap(find.byTooltip('Pause'));
    await tester.pumpAndSettle();
    expect(store.active!.revision, 0);
    expect(store.active!.activeMs, cue.leadMs);
    now += 9000;
    await tester.pump(const Duration(seconds: 9));
    await _click(tester, 'Resume');
    await _click(tester, cue.lead == DualChannel.number ? spatial : number);
    expect(find.text('Correct'), findsNWidgets(2));
    final pair = store.active!.rounds.single;
    expect(store.active!.activeMs, cue.leadMs);
    final beforePause = cue.lead == DualChannel.spatial
        ? pair.spatial
        : pair.number;
    final afterPause = cue.lead == DualChannel.spatial
        ? pair.number
        : pair.spatial;
    expect(beforePause.latencyMs, cue.leadMs);
    expect(afterPause.latencyMs, isNull);
  });

  testWidgets(
    'recovered pair accuracy survives while repeated cue latencies are excluded',
    (tester) async {
      final store = _Store();
      var now = 0;
      await _open(tester, store, nowMs: () => now);
      await _click(tester, 'Timed cues');
      await _click(tester, 'Start dual task');
      final cue = store.active!.replay().cue;
      await tester.pumpWidget(const SizedBox.shrink());
      now += 10000;
      await _open(tester, store, nowMs: () => now);
      await _click(tester, 'Resume');
      now += cue.leadMs;
      await tester.pump(Duration(milliseconds: cue.leadMs));
      await tester.pump();
      await _click(tester, cue.number.isOdd ? 'Odd' : 'Even');
      await _click(
        tester,
        cue.target == cue.signal ? 'Same position' : 'Different positions',
      );
      expect(find.text('Correct'), findsNWidgets(2));
      final pair = store.active!.rounds.single;
      expect(pair.spatial.latencyMs, isNull);
      expect(pair.number.latencyMs, isNull);
    },
  );

  testWidgets('self-paced pair preserves only visible time through recovery', (
    tester,
  ) async {
    final store = _Store();
    var now = 0;
    await _open(tester, store, nowMs: () => now);
    await _click(tester, 'Start dual task');
    final cue = store.active!.replay().cue;
    now += 750;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pumpAndSettle();
    expect(store.active!.activeMs, 750);
    expect(store.active!.revision, 0);
    now += 10000;
    await tester.pumpWidget(const SizedBox.shrink());
    await _open(tester, store, nowMs: () => now);
    await _click(tester, 'Resume');
    now += 250;
    await _click(tester, cue.number.isOdd ? 'Odd' : 'Even');
    now += 500;
    await _click(
      tester,
      cue.target == cue.signal ? 'Same position' : 'Different positions',
    );
    expect(find.text('Correct'), findsNWidgets(2));
    expect(store.active!.activeMs, 1500);
    expect(store.active!.rounds.single.spatial.latencyMs, isNull);
    expect(store.active!.rounds.single.number.latencyMs, isNull);
  });
}

Future<void> _open(
  WidgetTester tester,
  _Store store, {
  int Function()? nowMs,
  Locale locale = const Locale('en'),
}) async {
  tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
  await tester.pumpWidget(
    MaterialApp(
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: DualTaskScreen(initialSeed: 18, store: store, nowMs: nowMs),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _click(WidgetTester tester, String label) async {
  final control = find.text(label, skipOffstage: false);
  await tester.ensureVisible(control);
  await tester.pump();
  await tester.tap(control);
  await tester.pump();
  // The verdict stays; the next pair has not come yet.
  await tester.pump(const Duration(milliseconds: 600));
}

class _Store implements DualSessionStore {
  DualSession? active;
  DualSession? latest;

  @override
  Future<DualSession?> activeDual() async => active;

  @override
  Future<DualSession?> latestDualResult() async => latest;

  @override
  Future<DualSession> startDual({
    required int seed,
    required DualTier tier,
    required bool timed,
    bool measureActiveTime = false,
  }) async => active ??= DualSession(
    id: 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa',
    seed: seed,
    tier: tier,
    timed: timed,
    rounds: const [],
    activeMs: measureActiveTime ? 0 : null,
  );

  @override
  Future<DualSession> saveDual(
    DualSession previous,
    DualResult result, {
    int? activeMs,
  }) async {
    final next = previous.advance(result, 10, measuredMs: activeMs);
    if (next.completedMs == null) {
      active = next;
    } else {
      active = null;
      latest = next;
    }
    return next;
  }

  @override
  Future<DualSession> saveDualActiveTime(
    DualSession previous,
    int activeMs,
  ) async => active = previous.withActiveTime(activeMs);

  @override
  Future<void> discardDual(DualSession session) async => active = null;
}
