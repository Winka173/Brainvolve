import 'package:cognivia/games/framework/level_map.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Widget host(Widget child) => MaterialApp(
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: Scaffold(body: child),
  );

  testWidgets('open stops select, locked stops do not', (tester) async {
    int? picked;
    await tester.pumpWidget(
      host(
        LevelMap(
          selected: 3,
          open: 3,
          done: const {1, 2},
          onSelect: (level) => picked = level,
        ),
      ),
    );
    await tester.pumpAndSettle();
    final handle = tester.ensureSemantics();
    await tester.tap(find.bySemanticsLabel('Level 2'));
    expect(picked, 2);
    picked = null;
    await tester.tap(find.bySemanticsLabel('Level 4'), warnIfMissed: false);
    expect(picked, isNull);
    handle.dispose();
  });

  testWidgets('only a window around the open level is built', (tester) async {
    await tester.pumpWidget(
      host(
        LevelMap(selected: 500, open: 500, done: const {}, onSelect: (_) {}),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Level 485'), findsOneWidget);
    expect(find.bySemanticsLabel('Level 484'), findsNothing);
    expect(find.bySemanticsLabel('Level 510'), findsOneWidget);
    expect(find.bySemanticsLabel('Level 511'), findsNothing);
  });
}
