import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/games/problem_solving/route_optimizer_screen.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Vietnamese practice at 200% finds the cheaper way round', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final store = MemorySqlStore(NativeDatabase.memory());
    addTearDown(store.close);
    await tester.binding.setSurfaceSize(const Size(320, 1400));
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
        home: RouteOptimizerScreen(initialSeed: 61, store: store),
      ),
    );
    await tester.pumpAndSettle();
    await tap(tester, find.text(copy.tutorial));
    final road = copy.routeOptimizerRoad;
    await tap(
      tester,
      find.bySemanticsLabel(
        copy.routeOptimizerPlace(
          'C',
          copy.routeOptimizerPlain,
          '${road('A', 3)}, ${road('D', 2)}',
        ),
      ),
    );
    await tap(
      tester,
      find.bySemanticsLabel(
        copy.routeOptimizerPlace(
          'D',
          copy.routeOptimizerGoal,
          '${road('B', 9)}, ${road('C', 2)}',
        ),
      ),
    );
    await tap(tester, find.text(copy.routeOptimizerCheck));
    expect(find.text(copy.routeOptimizerCorrect(5)), findsOneWidget);
    expect(await store.activeRouteOptimizer(), isNull);
    expect(tester.takeException(), isNull);
    semantics.dispose();
  });
}

Future<void> tap(WidgetTester tester, Finder control) async {
  await tester.ensureVisible(control);
  await tester.tap(control);
  await tester.pumpAndSettle();
}
