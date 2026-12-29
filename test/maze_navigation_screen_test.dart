import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/games/spatial/maze_navigation_screen.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

Future<AppLocalizations> open(
  WidgetTester tester,
  MemorySqlStore store,
  Locale locale,
) async {
  await tester.binding.setSurfaceSize(const Size(320, 900));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  tester.platformDispatcher.textScaleFactorTestValue = 2;
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
  await tester.pumpWidget(
    MaterialApp(
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: ThemeData.dark(),
      home: MazeNavigationScreen(initialSeed: 61, store: store),
    ),
  );
  await tester.pumpAndSettle();
  final copy = lookupAppLocalizations(locale);
  await tap(tester, find.text(copy.tutorial));
  return copy;
}

void main() {
  testWidgets('Vietnamese practice at 200% reaches the exit with buttons', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final store = MemorySqlStore(NativeDatabase.memory());
    addTearDown(store.close);
    final copy = await open(tester, store, const Locale('vi'));
    expect(
      find.bySemanticsLabel(
        copy.mazeNavigationMap(
          3,
          1,
          1,
          3,
          3,
          '${copy.mazeNavigationRight}, ${copy.mazeNavigationDown}',
        ),
      ),
      findsOneWidget,
    );
    for (final label in [
      copy.directionRushRight,
      copy.directionRushDown,
      copy.directionRushDown,
      copy.directionRushRight,
    ]) {
      await tap(tester, find.bySemanticsLabel(label));
    }
    expect(find.text(copy.mazeNavigationSolved), findsOneWidget);
    expect(find.text(copy.mazeNavigationReview(4, 4)), findsOneWidget);
    expect(await store.activeMazeNavigation(), isNull);
    expect(tester.takeException(), isNull);
    semantics.dispose();
  });

  testWidgets('arrow keys move through the practice maze', (tester) async {
    final store = MemorySqlStore(NativeDatabase.memory());
    addTearDown(store.close);
    final copy = await open(tester, store, const Locale('en'));
    for (final key in [
      LogicalKeyboardKey.arrowDown,
      LogicalKeyboardKey.arrowRight,
      LogicalKeyboardKey.arrowDown,
      LogicalKeyboardKey.arrowUp,
      LogicalKeyboardKey.arrowDown,
      LogicalKeyboardKey.arrowRight,
    ]) {
      await tester.sendKeyEvent(key);
      await tester.pumpAndSettle();
    }
    expect(find.text(copy.mazeNavigationSolved), findsOneWidget);
    expect(find.text(copy.mazeNavigationReview(6, 4)), findsOneWidget);
  });
}

Future<void> tap(WidgetTester tester, Finder control) async {
  await tester.ensureVisible(control);
  await tester.tap(control);
  await tester.pumpAndSettle();
}
