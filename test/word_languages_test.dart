import 'package:cognivia/games/language/letter_hive_rules.dart';
import 'package:cognivia/games/language/word_builder_rules.dart';
import 'package:cognivia/games/language/word_grid_rules.dart';
import 'package:flutter_test/flutter_test.dart';

/// The written-down language lists must say what the content says.
void main() {
  test('the word games list every language whose words are enough', () {
    expect(WordBoard.languages, [
      for (final language in WordLanguage.values)
        if (WordBoard.qualifies(language)) language,
    ]);
  });

  test('Letter Hive and Word Grid list every language that builds decks', () {
    expect(LetterHiveDeck.languages, [
      for (final language in WordBoard.languages)
        if (LetterHiveDeck.qualifies(language)) language,
    ]);
    expect(WordGridDeck.languages, [
      for (final language in WordBoard.languages)
        if (WordGridDeck.qualifies(language)) language,
    ]);
  });
}
