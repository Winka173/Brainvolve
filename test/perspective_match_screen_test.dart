import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/games/spatial/perspective_match_rules.dart';
import 'package:cognivia/games/spatial/perspective_match_screen.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'Vietnamese at 200% exposes inspection and consistent direction after rotating',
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
          home: PerspectiveMatchScreen(initialSeed: 61, store: store),
        ),
      );
      await tester.pumpAndSettle();
      await _tap(tester, find.text(copy.tutorial));
      expect(
        find.text(copy.perspectiveMatchPrompt(copy.perspectiveMatchFront)),
        findsOneWidget,
      );
      await _tap(tester, find.text(copy.perspectiveMatchRotate));
      expect(find.text(copy.perspectiveMatchCamera(90)), findsOneWidget);
      await _tap(tester, find.text(copy.perspectiveMatchInspect));
      expect(
        find.bySemanticsLabel(copy.perspectiveMatchHeight(1, 1, 2)),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel(copy.perspectiveMatchHeight(2, 2, 0)),
        findsOneWidget,
      );
      final index = PerspectiveMatchDeck.practice().puzzles.first.answerIndex;
      await _tap(tester, find.text(copy.perspectiveMatchChoice(index + 1)));
      expect(
        find.text(copy.perspectiveMatchCorrect(index + 1)),
        findsOneWidget,
      );
      expect(find.text(copy.perspectiveMatchSideRule), findsOneWidget);
      await _tap(tester, find.text(copy.sequenceNextRound));
      expect(
        find.text(copy.perspectiveMatchPrompt(copy.perspectiveMatchTop)),
        findsOneWidget,
      );
      expect(await store.activePerspectiveMatch(), isNull);
      expect(tester.takeException(), isNull);
      semantics.dispose();
    },
  );
}

Future<void> _tap(WidgetTester tester, Finder control) async {
  await tester.ensureVisible(control);
  await tester.tap(control);
  await tester.pumpAndSettle();
}
