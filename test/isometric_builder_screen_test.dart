import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/games/spatial/isometric_builder_screen.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Vietnamese practice at 200% builds the model from its views', (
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
        home: IsometricBuilderScreen(initialSeed: 61, store: store),
      ),
    );
    await tester.pumpAndSettle();
    await tap(tester, find.text(copy.tutorial));
    for (final label in [
      copy.isometricBuilderTopLabel('1 0 · 1 1'),
      copy.isometricBuilderFrontLabel('2 1'),
      copy.isometricBuilderRightLabel('2 1'),
    ]) {
      expect(find.bySemanticsLabel(label), findsOneWidget);
    }
    Finder cell(int row, int column, String state) =>
        find.bySemanticsLabel(copy.blockConstructionCell(row, column, state));
    for (final (row, column) in [(1, 1), (2, 1), (2, 2)]) {
      await tap(tester, cell(row, column, copy.blockConstructionOpen));
    }
    await tap(tester, find.text(copy.blockConstructionLayer(2)));
    await tap(tester, cell(2, 1, copy.blockConstructionOpen));
    await tap(tester, find.text(copy.isometricBuilderCheck));
    expect(find.text(copy.isometricBuilderMatched), findsOneWidget);
    expect(await store.activeIsometricBuilder(), isNull);
    expect(tester.takeException(), isNull);
    semantics.dispose();
  });
}

Future<void> tap(WidgetTester tester, Finder control) async {
  await tester.ensureVisible(control);
  await tester.tap(control);
  await tester.pumpAndSettle();
}
