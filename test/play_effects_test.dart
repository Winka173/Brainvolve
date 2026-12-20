import 'package:cognivia/games/framework/answer_feedback.dart';
import 'package:cognivia/games/framework/play_effects.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Widget host(Widget child) => MaterialApp(
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: Scaffold(body: Center(child: child)),
  );

  testWidgets('right answers burst, fly orbs to the target and settle', (
    tester,
  ) async {
    final target = GlobalKey();
    var arrived = 0;
    Widget board(int round, bool reviewing, bool correct) => host(
      Column(
        children: [
          SizedBox(key: target, width: 20, height: 20),
          AnswerFeedback(
            round: round,
            reviewing: reviewing,
            correct: correct,
            flyTarget: target,
            onOrbsArrived: () => arrived++,
            child: const SizedBox(width: 200, height: 200),
          ),
        ],
      ),
    );
    for (var round = 0; round < 6; round++) {
      await tester.pumpWidget(board(round, false, false));
      await tester.tapAt(tester.getCenter(find.byType(AnswerFeedback)));
      await tester.pumpWidget(board(round, true, true));
      await tester.pump();
      expect(find.byType(TouchBurst), findsWidgets);
      await tester.pumpAndSettle();
    }
    expect(arrived, 6);
    // The fifth answer in a row shows a milestone word; a combo meter shows.
    expect(find.byType(ComboMeter), findsOneWidget);
    // A miss after a streak shatters the meter and everything settles.
    await tester.pumpWidget(board(6, false, false));
    await tester.pumpWidget(board(6, true, false));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('reduced motion skips effects but still reports arrival', (
    tester,
  ) async {
    var arrived = 0;
    Widget board(bool reviewing) => MediaQuery(
      data: const MediaQueryData(disableAnimations: true),
      child: host(
        AnswerFeedback(
          round: 0,
          reviewing: reviewing,
          correct: true,
          flyTarget: GlobalKey(),
          onOrbsArrived: () => arrived++,
          child: const SizedBox(width: 100, height: 100),
        ),
      ),
    );
    await tester.pumpWidget(board(false));
    await tester.pumpWidget(board(true));
    await tester.pumpAndSettle();
    expect(find.byType(TouchBurst), findsNothing);
    expect(arrived, 1);
  });
}
