import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/games/memory/story_recall_screen.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/recall_games.dart';

void main() {
  testWidgets(
    'Vietnamese large text conceals the passage and restores its evidence only in review',
    (tester) async {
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
          home: StoryRecallScreen(initialSeed: 61, store: store),
        ),
      );
      await tester.pumpAndSettle();
      await _tap(tester, copy.tutorial);
      expect(find.text('Chuyến giao hàng sớm'), findsOneWidget);
      final paragraph = find.textContaining('Mai mang một giỏ lê');
      expect(paragraph, findsOneWidget);
      await pressOnly(tester, find.text(copy.storyRecallHide));
      expect(paragraph, findsNothing);
      final ask = find.widgetWithText(FilledButton, copy.storyRecallAsk);
      expect(tester.widget<FilledButton>(ask).onPressed, isNull);
      await tester.pump(const Duration(seconds: 1));
      await _tap(tester, copy.storyRecallAsk);
      expect(paragraph, findsNothing);
      await _tap(tester, 'lê');
      expect(find.text(copy.storyRecallAnswer('lê')), findsOneWidget);
      expect(paragraph, findsOneWidget);
      await _tap(tester, copy.practiceDone);
      expect(await store.activeStoryRecall(), isNull);
      expect(tester.takeException(), isNull);
    },
  );
}

Future<void> _tap(WidgetTester tester, String label) async {
  final control = find.text(label);
  await tester.ensureVisible(control);
  await tester.tap(control);
  await tester.pumpAndSettle();
}
