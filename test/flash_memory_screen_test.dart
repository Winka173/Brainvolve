import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/games/memory/flash_memory_screen.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('large Vietnamese scene conceals all attributes before grading', (
    tester,
  ) async {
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
        home: FlashMemoryScreen(initialSeed: 61, store: store),
      ),
    );
    await tester.pumpAndSettle();
    await _tap(tester, find.text(copy.tutorial));
    final cup = copy.objectRecallFamily('cup');
    final observed = copy.flashMemoryObserved(
      cup,
      2,
      copy.objectRecallMark('dots'),
      copy.flashMemorySetting('tray'),
    );
    expect(find.bySemanticsLabel(observed), findsOneWidget);
    expect(find.text(copy.flashMemoryQuantity(2)), findsNothing);
    await tester.pump(const Duration(seconds: 7));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel(observed), findsNothing);
    expect(find.text(copy.flashMemoryPrompt('quantity', cup)), findsOneWidget);
    await _tap(tester, find.text(copy.flashMemoryQuantity(2)));
    expect(
      find.text(copy.flashMemoryCorrect(copy.flashMemoryQuantity(2))),
      findsOneWidget,
    );
    expect(find.bySemanticsLabel(observed), findsOneWidget);
    await _tap(tester, find.text(copy.practiceDone));
    expect(await store.activeFlashMemory(), isNull);
    expect(tester.takeException(), isNull);
  });
}

Future<void> _tap(WidgetTester tester, Finder control) async {
  await tester.ensureVisible(control);
  await tester.tap(control);
  await tester.pumpAndSettle();
}
