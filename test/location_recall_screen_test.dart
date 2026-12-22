import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/games/memory/location_recall_screen.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/recall_games.dart';

void main() {
  testWidgets(
    'Vietnamese 200% map shows landmark and site names without leaking concealed pins',
    (tester) async {
      final semantics = tester.ensureSemantics();
      final store = MemorySqlStore(NativeDatabase.memory());
      addTearDown(store.close);
      await tester.binding.setSurfaceSize(const Size(320, 790));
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
          home: LocationRecallScreen(initialSeed: 61, store: store),
        ),
      );
      await tester.pumpAndSettle();
      await _tap(tester, find.text(copy.tutorial));
      final beacon = find.bySemanticsLabel(
        copy.locationRecallAt(
          copy.locationRecallBeacon,
          copy.locationRecallHarbor,
        ),
      );
      expect(beacon, findsOneWidget);
      await pressOnly(tester, find.text(copy.locationRecallHide));
      expect(beacon, findsNothing);
      final begin = find.widgetWithText(FilledButton, copy.locationRecallStart);
      expect(tester.widget<FilledButton>(begin).onPressed, isNull);
      await tester.pump(const Duration(seconds: 1));
      await _tap(tester, find.text(copy.locationRecallStart));
      await _tap(tester, find.bySemanticsLabel(copy.locationRecallCrossroads));
      await _tap(tester, find.text(copy.locationRecallUndo));
      await _tap(tester, find.bySemanticsLabel(copy.locationRecallHarbor));
      await _tap(tester, find.bySemanticsLabel(copy.locationRecallCrossroads));
      await _tap(tester, find.text(copy.locationRecallCheck));
      expect(find.text(copy.locationRecallGrade(2, 2)), findsOneWidget);
      await _tap(tester, find.text(copy.practiceDone));
      expect(await store.activeLocationRecall(), isNull);
      expect(tester.takeException(), isNull);
      semantics.dispose();
    },
  );
}

Future<void> _tap(WidgetTester tester, Finder control) async {
  await tester.ensureVisible(control);
  await tester.tap(control);
  await tester.pumpAndSettle();
}
