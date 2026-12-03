import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/games/spatial/three_d_rotation_screen.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Vietnamese practice at 200% matches using the named X control', (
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
        home: ThreeDRotationScreen(initialSeed: 61, store: store),
      ),
    );
    await tester.pumpAndSettle();

    await tap(tester, find.text(copy.tutorial));
    expect(find.text(copy.threeDRotationPrompt), findsOneWidget);
    expect(find.text(copy.threeDRotationAxisY), findsNothing);
    expect(
      find.bySemanticsLabel(RegExp('^${copy.threeDRotationTarget}')),
      findsOneWidget,
    );
    await tap(tester, find.bySemanticsLabel(copy.threeDRotationTurn('X', 90)));
    await tap(tester, find.text(copy.threeDRotationCheck));
    expect(find.text(copy.threeDRotationMatched), findsOneWidget);
    expect(await store.activeThreeDRotation(), isNull);
    expect(tester.takeException(), isNull);
    semantics.dispose();
  });
}

Future<void> tap(WidgetTester tester, Finder control) async {
  await tester.ensureVisible(control);
  await tester.tap(control);
  await tester.pumpAndSettle();
}
