import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/games/problem_solving/circuit_puzzle_screen.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Vietnamese practice at 200% lights the lamp', (tester) async {
    final semantics = tester.ensureSemantics();
    final store = MemorySqlStore(NativeDatabase.memory());
    addTearDown(store.close);
    await tester.binding.setSurfaceSize(const Size(320, 1200));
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
        home: CircuitPuzzleScreen(initialSeed: 61, store: store),
      ),
    );
    await tester.pumpAndSettle();
    await tap(tester, find.text(copy.tutorial));
    final off = copy.circuitPuzzleOff;
    final on = copy.circuitPuzzleOn;
    expect(
      find.bySemanticsLabel(
        copy.circuitPuzzleGate('G1', copy.circuitPuzzleAnd('A', 'B')),
      ),
      findsOneWidget,
    );
    await tap(
      tester,
      find.bySemanticsLabel(copy.circuitPuzzleSwitch('A', off)),
    );
    await tap(
      tester,
      find.bySemanticsLabel(copy.circuitPuzzleSwitch('B', off)),
    );
    expect(
      find.bySemanticsLabel(copy.circuitPuzzleLamp(1, 'G1', on, on)),
      findsOneWidget,
    );
    await tap(tester, find.text(copy.circuitPuzzleCheck));
    expect(find.text(copy.circuitPuzzleCorrect), findsOneWidget);
    expect(await store.activeCircuitPuzzle(), isNull);
    expect(tester.takeException(), isNull);
    semantics.dispose();
  });
}

Future<void> tap(WidgetTester tester, Finder control) async {
  await tester.ensureVisible(control);
  await tester.tap(control);
  await tester.pumpAndSettle();
}
