import 'package:cognivia/games/framework/session_pause_panel.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final copy = lookupAppLocalizations(const Locale('en'));

  Future<void> pump(
    WidgetTester tester, {
    required bool locked,
    required VoidCallback onResume,
    VoidCallback? onDiscard,
  }) => tester.pumpWidget(
    MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: SessionPausePanel(
          message: 'Round 3 restored',
          locked: locked,
          onResume: onResume,
          onDiscard: onDiscard,
        ),
      ),
    ),
  );

  testWidgets('resume and discard call back unless locked', (tester) async {
    var resumed = 0, discarded = 0;
    await pump(
      tester,
      locked: false,
      onResume: () => resumed++,
      onDiscard: () => discarded++,
    );
    expect(find.text(copy.paused), findsOneWidget);
    expect(find.text('Round 3 restored'), findsOneWidget);
    await tester.tap(find.text(copy.resume));
    await tester.tap(find.text(copy.discardSession));
    expect((resumed, discarded), (1, 1));

    await pump(tester, locked: true, onResume: () => resumed++);
    expect(find.text(copy.discardSession), findsNothing);
    await tester.tap(find.text(copy.resume));
    expect(resumed, 1);
  });
}
