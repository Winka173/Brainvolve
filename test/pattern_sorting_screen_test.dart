import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/games/patterns/pattern_sorting_rules.dart';
import 'package:cognivia/games/patterns/pattern_sorting_screen.dart';
import 'package:cognivia/games/speed/flash_compare_screen.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/shown.dart';

void main() {
  testWidgets('Vietnamese practice at 200% sorts the cards by colour', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final store = MemorySqlStore(NativeDatabase.memory());
    addTearDown(store.close);
    await tester.binding.setSurfaceSize(const Size(320, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    const locale = Locale('vi');
    final copy = lookupAppLocalizations(locale);
    await tester.pumpWidget(
      MaterialApp(
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: ThemeData.dark(),
        home: PatternSortingScreen(initialSeed: 61, store: store),
      ),
    );
    await tester.pumpAndSettle();
    await tap(tester, find.text(copy.tutorial));
    final cards = PatternSortingDeck.practice().puzzles.single.cards;
    for (final (index, group) in [(0, 1), (1, 1), (2, 2), (3, 2)]) {
      for (var label = 0; label < group; label++) {
        await tap(
          tester,
          find.bySemanticsLabel(
            copy.patternSortingCard(
              index + 1,
              cardName(copy, cards[index]),
              groupName(copy, label),
            ),
          ),
        );
      }
    }
    await tap(tester, find.text(copy.patternSortingCheck));
    expect(shown(copy.patternSortingCorrect), findsWidgets);
    expect(await store.activePatternSorting(), isNull);
    expect(tester.takeException(), isNull);
    semantics.dispose();
  });
}

Future<void> tap(WidgetTester tester, Finder control) async {
  await tester.ensureVisible(control);
  await tester.tap(control);
  await tester.pumpAndSettle();
}
