import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/games/memory/visual_snapshot_screen.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/recall_games.dart';
import 'support/play_games.dart';

void main() {
  testWidgets(
    'Vietnamese large text exposes coordinates and feedback for a wrong rotation',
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
          home: VisualSnapshotScreen(initialSeed: 61, store: store),
        ),
      );
      await tester.pumpAndSettle();
      await _tap(tester, find.text(copy.tutorial));
      final top = copy.memoryPathCoordinate(1, 2);
      final bottom = copy.memoryPathCoordinate(3, 2);
      final clue = find.bySemanticsLabel(
        copy.visualSnapshotObjectAt(
          copy.visualSnapshotArrow,
          top,
          copy.visualSnapshotEast,
        ),
      );
      expect(clue, findsOneWidget);
      await pressOnly(tester, find.text(copy.visualSnapshotHide));
      expect(clue, findsNothing);
      final begin = find.widgetWithText(FilledButton, copy.visualSnapshotStart);
      expect(tester.widget<FilledButton>(begin).onPressed, isNull);
      await tester.pump(const Duration(seconds: 1));
      await _tap(tester, find.text(copy.visualSnapshotStart));
      await _tap(tester, find.bySemanticsLabel(top));
      await _tap(tester, find.text(copy.visualSnapshotRight));
      expect(clue, findsOneWidget);
      await _tap(tester, find.bySemanticsLabel(copy.visualSnapshotKey));
      await _tap(tester, find.bySemanticsLabel(bottom));
      await _tap(tester, find.text(copy.visualSnapshotCheck));
      expect(find.text(copy.visualSnapshotGrade(1, 2)), findsOneWidget);
      expect(
        spoken(
          copy.visualSnapshotCorrection(
            copy.visualSnapshotKey,
            copy.visualSnapshotLocation(bottom, copy.visualSnapshotUp),
            copy.visualSnapshotLocation(bottom, copy.visualSnapshotWest),
          ),
        ),
        findsOneWidget,
      );
      await _tap(tester, find.text(copy.practiceDone));
      expect(await store.activeVisualSnapshot(), isNull);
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
