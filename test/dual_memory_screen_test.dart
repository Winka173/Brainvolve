import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/games/memory/dual_memory_screen.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/recall_games.dart';

void main() {
  testWidgets(
    'Vietnamese large text announces both attributes and grades exact bindings',
    (tester) async {
      final semantics = tester.ensureSemantics();
      final store = MemorySqlStore(NativeDatabase.memory());
      addTearDown(store.close);
      await tester.binding.setSurfaceSize(const Size(320, 790));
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
          home: DualMemoryScreen(initialSeed: 61, store: store),
        ),
      );
      await tester.pumpAndSettle();
      await _tap(tester, find.text(copy.tutorial));
      final circleTwo = copy.dualMemoryPair(copy.dualMemoryCircle, 2);
      final squareThree = copy.dualMemoryPair(copy.dualMemorySquare, 3);
      final tagged = find.bySemanticsLabel(
        '${copy.dualMemoryTag('A')}, $circleTwo',
      );
      expect(tagged, findsOneWidget);
      await pressOnly(tester, find.text(copy.dualMemoryHide));
      expect(tagged, findsNothing);
      final begin = find.widgetWithText(FilledButton, copy.dualMemoryStart);
      expect(tester.widget<FilledButton>(begin).onPressed, isNull);
      await tester.pump(const Duration(seconds: 1));
      await _tap(tester, find.text(copy.dualMemoryStart));
      expect(find.text(copy.dualMemoryAsk('B')), findsOneWidget);
      final squareTwo = copy.dualMemoryPair(copy.dualMemorySquare, 2);
      await _tap(tester, find.bySemanticsLabel(squareTwo));
      expect(find.text(copy.dualMemoryAsk('A')), findsOneWidget);
      await _tap(tester, find.bySemanticsLabel(circleTwo));
      expect(find.text(copy.dualMemoryCount(1, 2)), findsOneWidget);
      expect(find.text(copy.dualMemorySelected(squareTwo)), findsOneWidget);
      expect(find.text(copy.dualMemoryExpected(squareThree)), findsOneWidget);
      await _tap(tester, find.text(copy.practiceDone));
      expect(await store.activeDualMemory(), isNull);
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
