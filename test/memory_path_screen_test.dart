import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/games/memory/memory_path_screen.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'Vietnamese practice conceals the numbered route and retains legal undo',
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
          home: MemoryPathScreen(initialSeed: 61, store: store),
        ),
      );
      await tester.pumpAndSettle();
      await _tap(tester, find.text(copy.tutorial));
      final second = copy.memoryPathCoordinate(1, 2);
      final third = copy.memoryPathCoordinate(2, 2);
      final fourth = copy.memoryPathCoordinate(3, 2);
      final fifth = copy.memoryPathCoordinate(3, 3);
      expect(
        find.bySemanticsLabel(copy.memoryPathKnown(2, second)),
        findsOneWidget,
      );
      await tester.pump(const Duration(seconds: 7));
      await tester.pumpAndSettle();
      expect(
        find.bySemanticsLabel(copy.memoryPathKnown(2, second)),
        findsNothing,
      );
      expect(find.text(copy.memoryPathProgress(0, 4)), findsOneWidget);
      await _tap(tester, find.bySemanticsLabel(third));
      expect(find.text(copy.memoryPathProgress(0, 4)), findsOneWidget);
      await _tap(tester, find.bySemanticsLabel(second));
      expect(find.text(copy.memoryPathProgress(1, 4)), findsOneWidget);
      await _tap(tester, find.bySemanticsLabel(third));
      await _tap(tester, find.text(copy.memoryPathUndo));
      expect(find.text(copy.memoryPathProgress(1, 4)), findsOneWidget);
      for (final coordinate in [third, fourth, fifth]) {
        await _tap(tester, find.bySemanticsLabel(coordinate));
      }
      await _tap(tester, find.text(copy.memoryPathCheck));
      expect(find.text(copy.memoryPathGrade(4, 4)), findsOneWidget);
      await _tap(tester, find.text(copy.practiceDone));
      expect(await store.activeMemoryPath(), isNull);
      expect(tester.takeException(), isNull);
    },
  );
}

Future<void> _tap(WidgetTester tester, Finder control) async {
  await tester.ensureVisible(control);
  await tester.tap(control);
  await tester.pumpAndSettle();
}
