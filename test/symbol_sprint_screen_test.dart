import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/games/speed/symbol_sprint_screen.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Vietnamese practice at 200% matches the target exactly', (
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
        home: SymbolSprintScreen(initialSeed: 61, store: store),
      ),
    );
    await tester.pumpAndSettle();
    await tap(tester, find.text(copy.tutorial));
    await tap(tester, find.text(copy.timedChoiceStart));
    expect(
      find.bySemanticsLabel(copy.symbolSprintTargets('1 0 · 1 1 · 1 1')),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel(copy.symbolSprintItem('1 0 · 1 1 · 1 1')),
      findsOneWidget,
    );
    final match = find.bySemanticsLabel(
      copy.colorRushOption(1, copy.symbolSprintMatch),
    );
    final miss = find.bySemanticsLabel(
      copy.colorRushOption(2, copy.symbolSprintNoMatch),
    );
    await tap(tester, match);
    await tap(tester, miss);
    await tester.sendKeyEvent(LogicalKeyboardKey.digit2);
    await tester.pumpAndSettle();
    await tap(tester, match);
    expect(find.text(copy.timedChoiceReview(4, 0, 0)), findsOneWidget);
    expect(await store.activeSymbolSprint(), isNull);
    expect(tester.takeException(), isNull);
    semantics.dispose();
  });
}

Future<void> tap(WidgetTester tester, Finder control) async {
  await tester.ensureVisible(control);
  await tester.tap(control);
  await tester.pumpAndSettle();
}
