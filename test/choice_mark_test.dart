import 'package:cognivia/games/framework/candy_mark.dart';
import 'package:cognivia/games/framework/answer_feedback.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('graded options mark the right answer and a wrong pick', (
    tester,
  ) async {
    final copy = lookupAppLocalizations(const Locale('en'));
    Widget option(String label, {required bool answer, required bool chosen}) =>
        ChoiceMark(
          reviewing: true,
          answer: answer,
          chosen: chosen,
          child: OutlinedButton(onPressed: null, child: Text(label)),
        );
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Column(
            children: [
              option('A', answer: true, chosen: false),
              option('B', answer: false, chosen: true),
              option('C', answer: false, chosen: false),
            ],
          ),
        ),
      ),
    );
    expect(find.byIcon(CandyIcons.check), findsOneWidget);
    expect(find.byIcon(CandyIcons.cross), findsOneWidget);
    final handle = tester.ensureSemantics();
    expect(
      tester.getSemantics(find.byType(ChoiceMark).first).value,
      copy.choiceMarkRight,
    );
    handle.dispose();
  });
}
