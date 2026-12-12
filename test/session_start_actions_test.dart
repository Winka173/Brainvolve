import 'package:cognivia/games/framework/session_start_actions.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final copy = lookupAppLocalizations(const Locale('en'));
  final calls = <String>[];

  Future<void> pump(
    WidgetTester tester, {
    bool locked = false,
    bool temporary = false,
    bool last = false,
  }) => tester.pumpWidget(
    MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: SessionStartActions(
          locked: locked,
          temporary: temporary,
          onStart: () => calls.add('start'),
          onTemporary: () => calls.add('temporary'),
          onTutorial: () => calls.add('tutorial'),
          onLastResult: last ? () => calls.add('last') : null,
          tutorialLabel: 'Examples',
        ),
      ),
    ),
  );

  testWidgets('start, temporary, tutorial and last result call back', (
    tester,
  ) async {
    await pump(tester, last: true);
    await tester.tap(find.text(copy.start));
    await tester.tap(find.text('Examples'));
    await tester.tap(find.text(copy.lastResult));
    await pump(tester, temporary: true);
    expect(find.text(copy.lastResult), findsNothing);
    await tester.tap(find.text(copy.logicTemporary));
    await pump(tester, locked: true, last: true);
    await tester.tap(find.text(copy.start));
    await tester.tap(find.text(copy.lastResult));
    expect(calls, ['start', 'tutorial', 'last', 'temporary']);
  });
}
