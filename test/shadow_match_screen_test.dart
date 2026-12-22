import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/games/spatial/shadow_match_rules.dart';
import 'package:cognivia/games/spatial/shadow_match_screen.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/play_games.dart';

void main() {
  testWidgets(
    'Vietnamese at 200% exposes the direction, height table and correct shadow',
    (tester) async {
      final semantics = tester.ensureSemantics();
      final store = MemorySqlStore(NativeDatabase.memory());
      addTearDown(store.close);
      await tester.binding.setSurfaceSize(const Size(320, 820));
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
          home: ShadowMatchScreen(initialSeed: 29, store: store),
        ),
      );
      await tester.pumpAndSettle();
      await tap(tester, find.text(copy.tutorial));
      expect(find.text(copy.shadowMatchShift(1, 1)), findsOneWidget);
      await tap(tester, find.text(copy.perspectiveMatchInspect));
      expect(
        find.bySemanticsLabel(copy.perspectiveMatchHeight(1, 1, 2)),
        findsOneWidget,
      );
      final answer = ShadowMatchDeck.practice().puzzles.single.answerIndex + 1;
      await tap(tester, spoken(copy.perspectiveMatchChoice(answer)));
      expect(spoken(copy.shadowMatchCorrect(answer)), findsWidgets);
      expect(find.text(copy.shadowMatchReview), findsOneWidget);
      expect(await store.activeShadowMatch(), isNull);
      expect(tester.takeException(), isNull);
      semantics.dispose();
    },
  );
}

Future<void> tap(WidgetTester tester, Finder control) async {
  await tester.ensureVisible(control);
  await tester.tap(control);
  await tester.pumpAndSettle();
}
