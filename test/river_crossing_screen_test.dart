import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/games/logic/river_crossing_rules.dart';
import 'package:cognivia/games/logic/river_crossing_screen.dart';
import 'package:cognivia/games/problem_solving/machine_round.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'Vietnamese 200% blocks an unsafe crossing and shows both banks',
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
          home: RiverCrossingScreen(initialSeed: 61, store: store),
        ),
      );
      await tester.pumpAndSettle();
      await _tap(tester, find.text(copy.tutorial));
      final loaded = find.widgetWithText(FilledButton, copy.riverCrossingCross);
      await _tap(tester, find.byKey(actionKey(RiverCrossingRun.toggle(0))));
      expect(tester.widget<FilledButton>(loaded).onPressed, isNull);
      expect(
        find.text(
          copy.riverCrossingUnsafe(
            copy.riverCrossingClover,
            copy.riverCrossingFern,
          ),
        ),
        findsOneWidget,
      );
      await _tap(tester, find.byKey(actionKey(RiverCrossingRun.toggle(0))));
      await _tap(tester, find.byKey(actionKey(RiverCrossingRun.toggle(1))));
      await _tap(tester, loaded);
      expect(
        find.bySemanticsLabel(
          copy.riverCrossingFerry(copy.riverCrossingFar, 0, 1),
        ),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel(
          '${copy.riverCrossingFar}. '
          '${copy.riverCrossingPassengers(copy.riverCrossingClover)}',
        ),
        findsOneWidget,
      );
      await _tap(tester, find.bySemanticsLabel(copy.riverCrossingUndo));
      expect(
        find.bySemanticsLabel(
          copy.riverCrossingFerry(copy.riverCrossingNear, 0, 1),
        ),
        findsOneWidget,
      );
      expect(find.text(copy.riverCrossingEffort(1, 7)), findsOneWidget);
      expect(await store.activeRiverCrossing(), isNull);
      expect(tester.takeException(), isNull);
      semantics.dispose();
    },
  );
}

Future<void> _tap(WidgetTester tester, Finder control) async {
  if (control.evaluate().isEmpty) await tester.scrollUntilVisible(control, 230);
  await tester.ensureVisible(control);
  await tester.tap(control);
  await tester.pumpAndSettle();
}
