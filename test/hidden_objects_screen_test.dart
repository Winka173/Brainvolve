import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/games/memory/hidden_objects_screen.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/recall_games.dart';

void main() {
  testWidgets(
    'Vietnamese practice hides object coordinates and permits exact placement and undo',
    (tester) async {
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
          home: HiddenObjectsScreen(initialSeed: 61, store: store),
        ),
      );
      await tester.pumpAndSettle();
      await _tap(tester, find.text(copy.tutorial));
      final cup = copy.objectRecallDescription(
        copy.objectRecallFamily('cup'),
        copy.objectRecallMark('bars'),
      );
      final cupCell = copy.memoryPathCoordinate(2, 3);
      final boatCell = copy.memoryPathCoordinate(1, 2);
      expect(
        find.bySemanticsLabel(copy.hiddenObjectsAt(cup, cupCell)),
        findsOneWidget,
      );
      await pressOnly(tester, find.text(copy.hiddenObjectsHide));
      expect(
        find.bySemanticsLabel(copy.hiddenObjectsAt(cup, cupCell)),
        findsNothing,
      );
      final findCells = find.widgetWithText(
        FilledButton,
        copy.hiddenObjectsFind,
      );
      expect(tester.widget<FilledButton>(findCells).onPressed, isNull);
      await tester.pump(const Duration(seconds: 1));
      await _tap(tester, findCells);
      expect(find.bySemanticsLabel(cup), findsOneWidget);
      await _tap(tester, find.bySemanticsLabel(cupCell));
      expect(
        find.bySemanticsLabel(copy.hiddenObjectsAt(cup, cupCell)),
        findsOneWidget,
      );
      await _tap(tester, find.text(copy.hiddenObjectsUndo));
      expect(
        find.bySemanticsLabel(copy.hiddenObjectsAt(cup, cupCell)),
        findsNothing,
      );
      await _tap(tester, find.bySemanticsLabel(cupCell));
      await _tap(tester, find.bySemanticsLabel(boatCell));
      await _tap(tester, find.text(copy.hiddenObjectsCheck));
      expect(find.text(copy.hiddenObjectsGrade(2, 2)), findsOneWidget);
      await _tap(tester, find.text(copy.practiceDone));
      expect(await store.activeHiddenObjects(), isNull);
      expect(tester.takeException(), isNull);
    },
  );
}

Future<void> _tap(WidgetTester tester, Finder target) async {
  await tester.ensureVisible(target);
  await tester.tap(target);
  await tester.pumpAndSettle();
}
