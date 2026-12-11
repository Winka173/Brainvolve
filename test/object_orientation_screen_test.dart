import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/games/spatial/object_orientation_screen.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Vietnamese practice at 200% answers from the traveller view', (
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
        home: ObjectOrientationScreen(initialSeed: 61, store: store),
      ),
    );
    await tester.pumpAndSettle();
    await tap(tester, find.text(copy.tutorial));
    expect(
      find.text(copy.objectOrientationPrompt(copy.objectOrientationStar)),
      findsOneWidget,
    );
    final star = copy.objectOrientationLandmark(
      copy.objectOrientationStar,
      2,
      4,
    );
    final circle = copy.objectOrientationLandmark(
      copy.objectOrientationCircle,
      4,
      7,
    );
    expect(
      find.bySemanticsLabel(
        copy.objectOrientationMap(
          7,
          4,
          4,
          copy.objectOrientationEast,
          '$star; $circle',
        ),
      ),
      findsOneWidget,
    );
    expect(find.text(copy.objectOrientationAheadRight), findsNothing);
    await tap(tester, find.text(copy.objectOrientationLeft));
    expect(find.text(copy.objectOrientationCorrect), findsOneWidget);
    expect(await store.activeObjectOrientation(), isNull);
    expect(tester.takeException(), isNull);
    semantics.dispose();
  });
}

Future<void> tap(WidgetTester tester, Finder control) async {
  await tester.ensureVisible(control);
  await tester.tap(control);
  await tester.pumpAndSettle();
}
