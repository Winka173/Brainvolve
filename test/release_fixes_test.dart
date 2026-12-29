import 'dart:ui' as ui;

import 'package:cognivia/core/storage/game_history.dart';
import 'package:cognivia/features/garden/garden_art.dart';
import 'package:cognivia/features/garden/garden_layout.dart';
import 'package:cognivia/features/insights/brain_score_card.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _Store implements GameHistoryStore {
  _Store(this.entries);

  final List<HistoryEntry> entries;

  @override
  Future<List<HistoryEntry>> historyForExport({GameDefinition? game}) async =>
      entries;

  @override
  Future<HistoryPage> completedHistory({
    GameDefinition? game,
    HistoryCursor? after,
    int limit = 20,
  }) async => (entries: entries, next: null);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test('a count is written in every language', () {
    for (final locale in AppLocalizations.supportedLocales) {
      final copy = lookupAppLocalizations(locale);
      for (final n in [3, 5, 21, 110]) {
        for (final text in [
          copy.libraryCount(n),
          copy.skillGames(n),
          copy.yearRecapDays(n),
          copy.historyExportCount(n),
        ]) {
          // Some languages write their own digits.
          final digits = RegExp(r'\p{Nd}', unicode: true).allMatches(text);
          expect(digits.length, '$n'.length, reason: '$locale $n: $text');
          if (RegExp('[0-9]').hasMatch(text)) {
            expect(text, contains('$n'), reason: '$locale');
          }
        }
      }
    }
  });

  for (final direction in TextDirection.values) {
    testWidgets('the two halves of a pond join ($direction)', (tester) async {
      await tester.pumpWidget(
        Directionality(
          textDirection: direction,
          child: const Center(
            child: SizedBox(
              width: 100 + GardenArt.gap,
              height: 50,
              child: Row(
                children: [
                  SizedBox(
                    width: 50,
                    child: GardenArt(decor: GardenDecor.pond, half: 0),
                  ),
                  SizedBox(width: GardenArt.gap),
                  SizedBox(
                    width: 50,
                    child: GardenArt(decor: GardenDecor.pond, half: 1),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      // Each plot shows its part of one picture lying in one place.
      final pictures = find.byType(Image);
      expect(
        tester.getTopLeft(pictures.first),
        tester.getTopLeft(pictures.last),
      );
    });
  }

  testWidgets('the bars of the Brain Score chart stay inside the card', (
    tester,
  ) async {
    final now = DateTime.now();
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: BrainScoreCard(
            store: _Store([
              for (var day = 0; day < 7; day++)
                HistoryEntry(
                  game: GameDefinition.values.first,
                  id: '$day',
                  completedAt: now.subtract(Duration(days: day)),
                  score: 80,
                  maximum: 100,
                  tier: 'starter',
                  timing: HistoryTiming.selfPaced,
                  variant: HistoryVariant.regular,
                  scoreVersion: 1,
                ),
            ]),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final chart = find.byWidgetPredicate(
      (w) => w is CustomPaint && '${w.painter.runtimeType}' == '_ChartPainter',
    );
    final width = tester.getSize(chart).width;
    var bars = 0;
    expect(
      chart,
      paints..everything((method, arguments) {
        if (method == #drawRRect) {
          final bar = arguments.first as ui.RRect;
          bars++;
          return bar.left >= 0 && bar.right <= width + .01;
        }
        return true;
      }),
    );
    expect(bars, greaterThan(1));
  });
}
