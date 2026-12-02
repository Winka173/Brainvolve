import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/games/logic/order_puzzle_screen.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'Vietnamese 200% reorders an exhibit and gives full credit for a valid alternative',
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
          home: OrderPuzzleScreen(initialSeed: 61, store: store),
        ),
      );
      await tester.pumpAndSettle();
      await _tap(tester, find.text(copy.tutorial));
      final shell = copy.orderPuzzleShell;
      final fossil = copy.orderPuzzleFossil;
      expect(
        find.bySemanticsLabel(copy.orderPuzzleAt(1, shell)),
        findsOneWidget,
      );
      await _tap(tester, find.byTooltip(copy.orderPuzzleDown(shell)));
      await _tap(tester, find.byTooltip(copy.orderPuzzleDown(shell)));
      expect(
        find.bySemanticsLabel(copy.orderPuzzleAt(1, fossil)),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel(copy.orderPuzzleAt(3, shell)),
        findsOneWidget,
      );
      await _tap(tester, find.text(copy.orderPuzzleCheck));
      expect(find.text(copy.orderPuzzleGrade(3, 3)), findsOneWidget);
      expect(find.text(copy.orderPuzzleAccepted), findsOneWidget);
      await _tap(tester, find.text(copy.practiceDone));
      expect(await store.activeOrderPuzzle(), isNull);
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
