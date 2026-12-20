import 'package:cognivia/games/framework/session_score_card.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('the card shows label, score and details in its tone', (
    tester,
  ) async {
    final copy = lookupAppLocalizations(const Locale('en'));
    final theme = ThemeData.light();
    Future<void> pump(Widget card) => tester.pumpWidget(
      MaterialApp(
        theme: theme,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: card),
      ),
    );
    await pump(
      const SessionScoreCard(points: 75, details: [Text('9 of 12 correct')]),
    );
    expect(find.text(copy.sessionScore), findsOneWidget);
    expect(find.text(copy.scoreCount(75, 100)), findsOneWidget);
    expect(find.text('9 of 12 correct'), findsOneWidget);
    // The card's gradient starts from the tone colour.
    Color background() =>
        ((tester.widget<Container>(find.byType(Container).first).decoration
                        as BoxDecoration?)
                    ?.gradient
                as LinearGradient?)!
            .colors
            .first;
    expect(background(), theme.colorScheme.secondaryContainer);

    await pump(
      const SessionScoreCard(
        points: 300,
        maximum: 500,
        label: 'Assessment',
        tone: ScoreCardTone.tertiary,
      ),
    );
    expect(find.text('Assessment'), findsOneWidget);
    expect(find.text(copy.scoreCount(300, 500)), findsOneWidget);
    expect(background(), theme.colorScheme.tertiaryContainer);
  });
}
