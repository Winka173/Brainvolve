import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/games/language/context_clues_screen.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Vietnamese practice at 200% picks the content language first', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final store = MemorySqlStore(NativeDatabase.memory());
    addTearDown(store.close);
    await tester.binding.setSurfaceSize(const Size(320, 1000));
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
        home: ContextCluesScreen(initialSeed: 61, store: store),
      ),
    );
    await tester.pumpAndSettle();
    await tap(tester, find.text(copy.tutorial));
    expect(find.text(copy.languageContentReview), findsOneWidget);
    await tap(tester, find.text(copy.vietnamese));
    expect(
      find.bySemanticsLabel(
        copy.languageWord(
          'Vùng đất khô cằn ấy đã ba năm không có mưa. "Khô cằn" nghĩa là gì?',
        ),
      ),
      findsOneWidget,
    );
    await tap(tester, find.text('1. rất khô và thiếu nước'));
    expect(find.text(copy.languageChoiceCorrect), findsOneWidget);
    expect(await store.activeContextClues(), isNull);
    expect(tester.takeException(), isNull);
    semantics.dispose();
  });
}

Future<void> tap(WidgetTester tester, Finder control) async {
  await tester.ensureVisible(control);
  await tester.tap(control);
  await tester.pumpAndSettle();
}
