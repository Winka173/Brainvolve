import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/games/problem_solving/flow_network_screen.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Vietnamese practice at 200% joins both pairs', (tester) async {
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
        home: FlowNetworkScreen(initialSeed: 61, store: store),
      ),
    );
    await tester.pumpAndSettle();
    await tap(tester, find.text(copy.tutorial));
    final amber = copy.colorRushAmberCircle;
    final green = copy.colorRushGreenTriangle;
    final empty = copy.gridTransformationEmpty;
    Future<void> cell(int r, int c, String state) =>
        tap(tester, find.bySemanticsLabel(copy.mosaicMatchCell(r, c, state)));
    await cell(1, 1, copy.flowNetworkEnd(amber));
    await cell(1, 2, empty);
    await cell(1, 3, copy.flowNetworkEnd(amber));
    await cell(2, 1, copy.flowNetworkEnd(green));
    await cell(2, 2, empty);
    await cell(2, 3, empty);
    await cell(3, 3, copy.flowNetworkEnd(green));
    expect(find.textContaining(copy.flowNetworkProgress(2, 2)), findsOneWidget);
    await tap(tester, find.text(copy.flowNetworkCheck));
    expect(find.text(copy.flowNetworkCorrect), findsOneWidget);
    expect(await store.activeFlowNetwork(), isNull);
    expect(tester.takeException(), isNull);
    semantics.dispose();
  });
}

Future<void> tap(WidgetTester tester, Finder control) async {
  await tester.ensureVisible(control);
  await tester.tap(control);
  await tester.pumpAndSettle();
}
