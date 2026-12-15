import 'package:cognivia/games/logic/futoshiki_rules.dart';
import 'package:cognivia/games/logic/futoshiki_screen.dart';
import 'package:cognivia/games/logic/grid_puzzle.dart';
import 'package:cognivia/games/logic/takuzu_rules.dart';
import 'package:cognivia/games/logic/takuzu_screen.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/grid_game_checks.dart';

Future<AppLocalizations> _open(WidgetTester tester, Widget screen) async {
  await tester.binding.setSurfaceSize(const Size(400, 2000));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  const locale = Locale('en');
  await tester.pumpWidget(
    MaterialApp(
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: screen,
    ),
  );
  await tester.pumpAndSettle();
  final copy = lookupAppLocalizations(locale);
  final start = find.text(copy.tutorial);
  await tester.ensureVisible(start);
  await tester.tap(start);
  await tester.pumpAndSettle();
  return copy;
}

Future<void> _tap(WidgetTester tester, Finder f) async {
  await tester.ensureVisible(f.first);
  await tester.tap(f.first);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('hints go row, cell, then fill the cell', (tester) async {
    final copy = await _open(
      tester,
      FutoshikiScreen(initialSeed: 61, store: memoryStore()),
    );
    final run = GridPuzzleRun(
      FutoshikiDeck.practice().puzzles,
      input: GridInput.pad,
    );
    final target = [
      for (var i = 0; i < run.puzzle.solution.length; i++)
        if (!run.isGiven(i)) i,
    ].first;
    final n = run.puzzle.cols;
    await _tap(tester, find.text(copy.gridHint));
    expect(find.text(copy.gridHintRow(target ~/ n + 1)), findsOneWidget);
    await _tap(tester, find.text(copy.gridHint));
    expect(
      find.text(copy.gridHintCell(target ~/ n + 1, target % n + 1)),
      findsOneWidget,
    );
    await _tap(tester, find.text(copy.gridHintFill));
    final filled = futoshikiLook.cellLabel(
      copy,
      run.puzzle,
      target,
      run.puzzle.solution[target],
    );
    expect(find.bySemanticsLabel(filled), findsOneWidget);
  });

  testWidgets('a broken rule is explained in words', (tester) async {
    final copy = await _open(
      tester,
      TakuzuScreen(initialSeed: 61, store: memoryStore()),
    );
    final run = GridPuzzleRun(TakuzuDeck.practice().puzzles);
    final p = run.puzzle;
    // Fill the first row's empty cells with 0 until it holds too many 0s.
    for (var c = 0; c < p.cols; c++) {
      if (run.isGiven(c)) continue;
      final label = copy.gridCellLabel(1, c + 1, copy.gridEmpty);
      await _tap(tester, find.bySemanticsLabel(label));
    }
    final zeros = [
      for (var c = 0; c < p.cols; c++) (p.givens[c] ?? 1),
    ].where((v) => v == 1).length;
    if (zeros > p.cols ~/ 2) {
      expect(
        find.text(copy.gridConflictBalance).evaluate().isNotEmpty ||
            find.text(copy.gridConflictThree).evaluate().isNotEmpty,
        isTrue,
      );
    }
  });
}
