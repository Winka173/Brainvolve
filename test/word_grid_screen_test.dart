import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/games/language/word_builder_rules.dart';
import 'package:cognivia/games/language/word_grid_rules.dart';
import 'package:cognivia/games/language/word_grid_screen.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'word_grid_storage_test.dart' show pathFor;

void main() {
  testWidgets(
    'Vietnamese practice at 200% and 320 px finds a word by tapping',
    (tester) async {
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
          home: WordGridScreen(initialSeed: 61, store: store),
        ),
      );
      await tester.pumpAndSettle();
      await tap(tester, find.text(copy.tutorial));
      final board = WordGridDeck.practice(
        WordLanguage.vietnamese,
      ).boards.single;
      final word = (board.words.toList()..sort()).first;
      for (final cell in pathFor(board, word)) {
        await tap(
          tester,
          find.bySemanticsLabel(
            copy.wordGridCell(
              cell ~/ 3 + 1,
              cell % 3 + 1,
              board.letters[cell].toUpperCase(),
            ),
          ),
        );
      }
      await tap(tester, find.text(copy.wordGridCheck));
      expect(find.text(copy.wordGridFound(1, 4)), findsOneWidget);
      expect(
        find.bySemanticsLabel(copy.wordGridList(word.toUpperCase())),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
      semantics.dispose();
    },
  );
}

Future<void> tap(WidgetTester tester, Finder control) async {
  await tester.ensureVisible(control.first);
  // The board above the letters takes the finger.
  await tester.tap(control.first, warnIfMissed: false);
  await tester.pumpAndSettle();
}
