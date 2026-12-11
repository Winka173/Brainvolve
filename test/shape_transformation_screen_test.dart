import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/games/spatial/shape_transformation_screen.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Vietnamese practice at 200% picks the turned shape', (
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
        home: ShapeTransformationScreen(initialSeed: 61, store: store),
      ),
    );
    await tester.pumpAndSettle();
    await tap(tester, find.text(copy.tutorial));
    expect(
      find.text(
        copy.shapeTransformationStep(1, copy.shapeTransformationTurnRight),
      ),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel(
        copy.shapeTransformationRows(
          copy.shapeTransformationSource,
          '1 0 · 1 0 · 1 1',
        ),
      ),
      findsOneWidget,
    );
    final first = copy.shapeTransformationRows(
      copy.shapeTransformationOption(1),
      '1 1 1 · 1 0 0',
    );
    await tap(tester, find.bySemanticsLabel(first));
    expect(find.text(copy.shapeTransformationCorrect), findsOneWidget);
    expect(await store.activeShapeTransformation(), isNull);
    expect(tester.takeException(), isNull);
    semantics.dispose();
  });
}

Future<void> tap(WidgetTester tester, Finder control) async {
  await tester.ensureVisible(control);
  await tester.tap(control);
  await tester.pumpAndSettle();
}
