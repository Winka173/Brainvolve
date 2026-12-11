import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/games/patterns/mosaic_match_screen.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Vietnamese practice at 200% turns tiles to match', (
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
        home: MosaicMatchScreen(initialSeed: 61, store: store),
      ),
    );
    await tester.pumpAndSettle();
    await tap(tester, find.text(copy.tutorial));
    final corners = [
      copy.mosaicMatchTopLeft,
      copy.mosaicMatchTopRight,
      copy.mosaicMatchBottomRight,
      copy.mosaicMatchBottomLeft,
    ];
    Future<void> turn(int row, int column, int times) async {
      for (var step = 0; step < times; step++) {
        await tap(
          tester,
          find.bySemanticsLabel(
            copy.mosaicMatchCell(row, column, corners[step]),
          ),
        );
      }
    }

    await turn(1, 2, 1);
    await turn(2, 1, 3);
    await turn(2, 2, 2);
    await tap(tester, find.text(copy.mosaicMatchCheck));
    expect(find.text(copy.mosaicMatchCorrect), findsOneWidget);
    expect(await store.activeMosaicMatch(), isNull);
    expect(tester.takeException(), isNull);
    semantics.dispose();
  });
}

Future<void> tap(WidgetTester tester, Finder control) async {
  await tester.ensureVisible(control);
  await tester.tap(control);
  await tester.pumpAndSettle();
}
