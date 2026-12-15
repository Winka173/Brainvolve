import 'package:characters/characters.dart';
import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/games/language/word_guess_screen.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Vietnamese practice at 200% and 320 px solves with the keys', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final store = MemorySqlStore(NativeDatabase.memory());
    addTearDown(store.close);
    await tester.binding.setSurfaceSize(const Size(320, 2400));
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
        home: WordGuessScreen(initialSeed: 61, store: store),
      ),
    );
    await tester.pumpAndSettle();
    await tap(tester, find.text(copy.tutorial));
    for (final letter in 'nhà'.characters) {
      await tap(
        tester,
        find.bySemanticsLabel(copy.wordGuessKey(letter.toUpperCase())),
      );
    }
    expect(find.text(copy.wordGuessTyping('NHÀ')), findsOneWidget);
    await tap(tester, find.bySemanticsLabel(copy.wordGuessEnter));
    expect(find.text(copy.wordGuessSolved(1)), findsOneWidget);
    expect(
      find.bySemanticsLabel(RegExp(copy.wordGuessCorrectLetter('N'))),
      findsWidgets,
    );
    expect(tester.takeException(), isNull);
    semantics.dispose();
  });
}

Future<void> tap(WidgetTester tester, Finder control) async {
  await tester.ensureVisible(control.first);
  await tester.tap(control.first);
  await tester.pumpAndSettle();
}
