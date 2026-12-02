import 'package:cognivia/core/storage/game_history.dart';
import 'package:cognivia/features/insights/training_activity_screen.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('activity recovers and fits 200 percent Vietnamese text', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 700);
    addTearDown(tester.view.reset);
    final store = _ActivityStore();
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('vi'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: const TextScaler.linear(2)),
          child: child!,
        ),
        home: TrainingActivityScreen(store: store),
      ),
    );
    await tester.pumpAndSettle();
    final copy = AppLocalizations.of(
      tester.element(find.byType(TrainingActivityScreen)),
    );
    expect(find.text(copy.historyLoadFailed), findsOneWidget);
    final retry = find.text(copy.activityRetry);
    await tester.ensureVisible(retry);
    await tester.tap(retry);
    await tester.pumpAndSettle();
    expect(find.text(copy.activitySessionsTotal(2)), findsOneWidget);
    expect(find.text(copy.activityDays(1)), findsOneWidget);
    expect(find.text(copy.activityActiveTime(1, 34)), findsOneWidget);
    expect(find.text(copy.activityTimeCoverage(1, 2)), findsOneWidget);
    final row = find.text(copy.historyExportCount(2));
    await tester.scrollUntilVisible(row, 140);
    expect(row, findsOneWidget);
    final year = find.text(copy.activityWindow(365));
    await tester.ensureVisible(year);
    await tester.pumpAndSettle();
    await tester.tap(year);
    await tester.pumpAndSettle();
    expect(find.text(copy.activityEmpty), findsOneWidget);
    expect(store.requested, [
      HistoryWindow.week,
      HistoryWindow.week,
      HistoryWindow.year,
    ]);
    expect(tester.takeException(), isNull);
  });
}

class _ActivityStore implements GameHistoryStore {
  final requested = <HistoryWindow>[];

  @override
  Future<List<HistoryActivityDay>> historyActivity(
    HistoryWindow window, {
    required DateTime asOf,
  }) async {
    requested.add(window);
    if (requested.length == 1) throw StateError('test storage failure');
    return window == HistoryWindow.week
        ? [
            (
              date: DateTime(2026, 3, 3),
              completions: 2,
              measuredSessions: 1,
              activeMs: 94000,
            ),
          ]
        : [];
  }

  @override
  Future<HistoryPage> completedHistory({
    GameDefinition? game,
    HistoryCursor? after,
    int limit = 20,
  }) => throw UnimplementedError();

  @override
  Future<List<HistoryEntry>> historyForExport({GameDefinition? game}) =>
      throw UnimplementedError();

  @override
  Future<HistoryExportPart> historyExportPart({
    GameDefinition? game,
    HistoryExportCursor? after,
  }) => throw UnimplementedError();
}
