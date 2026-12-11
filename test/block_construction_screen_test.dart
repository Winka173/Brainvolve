import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/games/spatial/block_construction_screen.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Vietnamese practice at 200% rebuilds the model layer by layer', (
    tester,
  ) async {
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
        home: BlockConstructionScreen(initialSeed: 61, store: store),
      ),
    );
    await tester.pumpAndSettle();

    await tap(tester, find.text(copy.tutorial));
    expect(find.text(copy.blockConstructionPrompt), findsOneWidget);
    expect(
      find.bySemanticsLabel(
        copy.blockConstructionModel(
          copy.blockConstructionTarget,
          copy.blockConstructionView(0),
          '2 1 · 1 0',
        ),
      ),
      findsOneWidget,
    );
    Finder cell(int row, int column, String state) =>
        find.bySemanticsLabel(copy.blockConstructionCell(row, column, state));
    await tap(tester, find.text(copy.blockConstructionLayer(2)));
    expect(cell(1, 1, copy.blockConstructionUnsupported), findsOneWidget);
    await tap(tester, find.text(copy.blockConstructionLayer(1)));
    for (final (row, column) in [(1, 1), (1, 2), (2, 1)]) {
      await tap(tester, cell(row, column, copy.blockConstructionOpen));
    }
    await tap(tester, find.text(copy.blockConstructionLayer(2)));
    await tap(tester, cell(1, 1, copy.blockConstructionOpen));
    expect(find.text(copy.blockConstructionCount(4)), findsOneWidget);
    await tap(tester, find.text(copy.blockConstructionCheck));
    expect(find.text(copy.blockConstructionMatched), findsOneWidget);
    expect(await store.activeBlockConstruction(), isNull);
    expect(tester.takeException(), isNull);
    semantics.dispose();
  });
}

Future<void> tap(WidgetTester tester, Finder control) async {
  await tester.ensureVisible(control);
  await tester.tap(control);
  await tester.pumpAndSettle();
}
