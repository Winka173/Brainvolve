import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/games/spatial/spatial_grid_screen.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Vietnamese practice at 200% places both shapes from clues', (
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
        home: SpatialGridScreen(initialSeed: 61, store: store),
      ),
    );
    await tester.pumpAndSettle();
    await tap(tester, find.text(copy.tutorial));
    final star = copy.objectOrientationStar;
    final circle = copy.objectOrientationCircle;
    expect(
      find.text('3. ${copy.spatialGridDirectlyLeft(star, circle)}'),
      findsOneWidget,
    );
    Finder cell(int row, int column, String content) =>
        find.bySemanticsLabel(copy.spatialGridCell(row, column, content));
    await tap(tester, cell(1, 2, copy.spatialGridEmpty));
    expect(cell(1, 2, star), findsOneWidget);
    await tap(tester, find.text(copy.spatialGridClear));
    await tap(tester, cell(1, 1, copy.spatialGridEmpty));
    await tap(tester, cell(1, 2, copy.spatialGridEmpty));
    expect(
      find.bySemanticsLabel(copy.spatialGridPlaced(circle)),
      findsOneWidget,
    );
    await tap(tester, find.text(copy.spatialGridCheck));
    expect(find.text(copy.spatialGridSolved), findsOneWidget);
    expect(await store.activeSpatialGrid(), isNull);
    expect(tester.takeException(), isNull);
    semantics.dispose();
  });
}

Future<void> tap(WidgetTester tester, Finder control) async {
  await tester.ensureVisible(control);
  await tester.tap(control);
  await tester.pumpAndSettle();
}
