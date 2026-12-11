import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/games/patterns/symmetry_screen.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Vietnamese practice at 200% completes the mirror image', (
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
        home: SymmetryScreen(initialSeed: 61, store: store),
      ),
    );
    await tester.pumpAndSettle();
    await tap(tester, find.text(copy.tutorial));
    expect(
      find.bySemanticsLabel(
        copy.symmetryGiven(copy.symmetryVertical, '1-1 2-2 3-1 3-2 4-2'),
      ),
      findsOneWidget,
    );
    await tap(
      tester,
      find.bySemanticsLabel(
        copy.symmetryChoice(
          copy.shapeTransformationOption(1),
          '1-4 2-3 3-3 3-4 4-3',
        ),
      ),
    );
    expect(find.text(copy.symmetryCorrect), findsOneWidget);
    expect(await store.activeSymmetry(), isNull);
    expect(tester.takeException(), isNull);
    semantics.dispose();
  });
}

Future<void> tap(WidgetTester tester, Finder control) async {
  await tester.ensureVisible(control);
  await tester.tap(control);
  await tester.pumpAndSettle();
}
