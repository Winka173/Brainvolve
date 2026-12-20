import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/games/memory/sequence_recall_rules.dart';
import 'package:cognivia/games/memory/sequence_recall_screen.dart';
import 'package:cognivia/games/memory/sequence_recall_session.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late MemorySqlStore store;
  setUp(() => store = MemorySqlStore(NativeDatabase.memory()));
  tearDown(() => store.close());

  Future<void> press(WidgetTester tester, String label) async {
    final button = find.text(label);
    await tester.ensureVisible(button);
    await tester.pump();
    await tester.tap(button);
    await tester.pumpAndSettle();
  }

  Future<void> open(
    WidgetTester tester, {
    Locale locale = const Locale('en'),
  }) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpWidget(
      MaterialApp(
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.push<void>(
                context,
                MaterialPageRoute(
                  builder: (_) =>
                      SequenceRecallScreen(initialSeed: 23, store: store),
                ),
              ),
              child: const Text('Open game'),
            ),
          ),
        ),
      ),
    );
    await press(tester, 'Open game');
  }

  testWidgets(
    'Back in round two offers Stay and preserves the checkpoint on Leave',
    (tester) async {
      var session = await store.startSequence(
        seed: 23,
        tier: SequenceTier.starter,
        pace: SequencePace.manual,
      );
      while (session.replay().round == 0) {
        final run = session.replay();
        final action = switch (run.phase) {
          SequencePhase.observe => SequenceRun.nextCue,
          SequencePhase.recall =>
            run.answer.length == run.sequence.length
                ? SequenceRun.submit
                : run.sequence[run.answer.length].toString(),
          SequencePhase.review => SequenceRun.nextRound,
          SequencePhase.complete => throw StateError('Expected more rounds'),
        };
        session = await store.saveSequence(
          session,
          action,
          activeMs: session.activeMs,
        );
      }
      await open(tester);
      await press(tester, 'Resume');
      await press(tester, 'Show next number');
      final cue = find.text('Number 2 of 3');
      expect(cue, findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Leave this round?'), findsOneWidget);
      expect(
        find.text('Your saved rounds will be available when you return.'),
        findsOneWidget,
      );
      expect(find.widgetWithText(FilledButton, 'Stay'), findsOneWidget);
      await press(tester, 'Stay');
      expect(cue, findsOneWidget);

      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      await press(tester, 'Leave');
      expect(find.text('Open game'), findsOneWidget);
      final restored = (await store.activeSequence())!.replay();
      expect(restored.round, 1);
      expect(restored.cueIndex, 1);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Vietnamese practice warns that leaving loses the round', (
    tester,
  ) async {
    await open(tester, locale: const Locale('vi'));
    await press(tester, 'Thử một lượt tập');
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Rời lượt chơi này?'), findsOneWidget);
    expect(find.text('Tiến độ trong vòng này sẽ mất.'), findsOneWidget);
    expect(find.text('Ở lại'), findsOneWidget);
    await press(tester, 'Rời đi');
    expect(find.text('Open game'), findsOneWidget);
    expect(await store.activeSequence(), isNull);
    expect(tester.takeException(), isNull);
  });
}
