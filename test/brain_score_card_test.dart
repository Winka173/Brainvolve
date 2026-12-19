import 'package:cognivia/core/storage/game_history.dart';
import 'package:cognivia/features/insights/brain_score_card.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _Store implements GameHistoryStore {
  _Store(this.entries);

  final List<HistoryEntry> entries;

  @override
  Future<HistoryPage> completedHistory({
    GameDefinition? game,
    HistoryCursor? after,
    int limit = 20,
  }) async => (entries: entries, next: null);

  @override
  Future<List<HistoryEntry>> historyForExport({GameDefinition? game}) async =>
      entries;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

HistoryEntry _entry(DateTime at, int score) => HistoryEntry(
  game: GameDefinition.values.first,
  id: '${at.microsecondsSinceEpoch}',
  completedAt: at,
  score: score,
  maximum: 100,
  tier: 'starter',
  timing: HistoryTiming.selfPaced,
  variant: HistoryVariant.regular,
  scoreVersion: 1,
);

void main() {
  testWidgets('card shows score, tier, note and range picker', (tester) async {
    final store = _Store([
      _entry(DateTime(2026, 12, 18, 10), 80),
      _entry(DateTime(2026, 12, 19, 9), 60),
    ]);
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: BrainScoreCard(store: store)),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Brain Score'), findsOneWidget);
    expect(find.text('Beginner'), findsOneWidget);
    expect(find.text('7D'), findsOneWidget);
    expect(find.text('30D'), findsOneWidget);
    expect(find.text('All'), findsOneWidget);
    expect(
      find.textContaining('not an IQ', findRichText: true),
      findsOneWidget,
    );
    await tester.tap(find.text('All'));
    await tester.pumpAndSettle();
    expect(find.text('Brain Score'), findsOneWidget);
  });
}
