import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/games/math/number_sorting_screen.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'Vietnamese at 200% supports dragging and moving values by keyboard',
    (tester) async {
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
          theme: ThemeData(platform: TargetPlatform.android),
          home: NumberSortingScreen(initialSeed: 61, store: store),
        ),
      );
      await tester.pumpAndSettle();
      await _tap(tester, find.text(copy.tutorial));
      expect(
        find.bySemanticsLabel(copy.numberSortingCard(1, '0,6')),
        findsOneWidget,
      );
      final drag = find.byType(ReorderableDelayedDragStartListener);
      await tester.ensureVisible(drag.at(2));
      final from = tester.getCenter(drag.at(2));
      final to = tester.getCenter(drag.at(0)) - const Offset(0, 14);
      final gesture = await tester.startGesture(from);
      await tester.pump(const Duration(milliseconds: 550));
      for (var step = 1; step <= 12; step++) {
        await gesture.moveTo(Offset.lerp(from, to, step / 12)!);
        await tester.pump(const Duration(milliseconds: 20));
      }
      await gesture.up();
      await tester.pumpAndSettle();
      expect(
        find.bySemanticsLabel(copy.numberSortingCard(1, '−1')),
        findsOneWidget,
      );
      final move = find.byTooltip(copy.numberSortingEarlier('−0,25'));
      await tester.ensureVisible(move);
      final node = Focus.of(
        tester.element(
          find.descendant(
            of: move,
            matching: find.byIcon(Icons.keyboard_arrow_up),
          ),
        ),
      );
      node.requestFocus();
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(
        find.bySemanticsLabel(copy.numberSortingCard(4, '−0,25')),
        findsOneWidget,
      );
      await _tap(tester, find.text(copy.numberSortingCheck));
      expect(find.text(copy.numberSortingTies), findsOneWidget);
      expect(find.text(copy.numberSortingSolution), findsOneWidget);
      await _tap(tester, find.text(copy.practiceDone));
      expect(await store.activeNumberSorting(), isNull);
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
