import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/games/language/spelling_challenge_rules.dart';
import 'package:cognivia/games/language/spelling_challenge_screen.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/shown.dart';

void main() {
  test('typed text matches ignoring case and spacing, not tone marks', () {
    expect(LanguageChoiceRun.typedMatches('  Necessary ', 'necessary'), isTrue);
    expect(LanguageChoiceRun.typedMatches('sẵn  sàng', 'sẵn sàng'), isTrue);
    expect(LanguageChoiceRun.typedMatches('sẳn sàng', 'sẵn sàng'), isFalse);
    expect(LanguageChoiceRun.typedMatches('', ''), isFalse);
    expect(LanguageChoiceRun.typedMatches('neccessary', 'necessary'), isFalse);
  });

  test('typed verdicts score like choices and are tallied apart', () {
    final run = SpellingChallengeRun(
      SpellingChallengeDeck(seed: 61, tier: SpellingChallengeTier.starter),
    );
    expect(run.canApply(LanguageChoiceRun.typedMatchAction), isFalse);
    expect(run.apply(ContentLanguage.english.action), isTrue);
    expect(run.apply(LanguageChoiceRun.typedMatchAction), isTrue);
    expect(run.correct, isTrue);
    expect(run.apply(LanguageChoiceRun.advanceAction), isTrue);
    expect(run.apply(LanguageChoiceRun.typedMissAction), isTrue);
    expect(run.correct, isFalse);
    expect((run.typed, run.typedCorrect, run.totalCorrect), (2, 1, 1));
  });

  testWidgets('typing the spelling in Vietnamese at 200% answers it', (
    tester,
  ) async {
    final store = MemorySqlStore(NativeDatabase.memory());
    addTearDown(store.close);
    await tester.binding.setSurfaceSize(const Size(320, 1200));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    const locale = Locale('vi');
    final copy = lookupAppLocalizations(locale);
    await tester.pumpWidget(
      MaterialApp(
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: ThemeData.dark(),
        home: SpellingChallengeScreen(initialSeed: 61, store: store),
      ),
    );
    await tester.pumpAndSettle();
    for (final label in [copy.tutorial, copy.vietnamese]) {
      await tester.ensureVisible(find.text(label));
      await tester.pumpAndSettle();
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
    }
    final field = find.byType(TextField);
    await tester.ensureVisible(field);
    await tester.enterText(field, '  Sẵn Sàng ');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(shown(copy.languageChoiceCorrect), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}
