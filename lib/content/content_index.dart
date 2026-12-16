import '../games/language/antonym_match_content.dart';
import '../games/language/context_clues_content.dart';
import '../games/language/grammar_fix_content.dart';
import '../games/language/missing_word_content.dart';
import '../games/language/reading_comprehension_content.dart';
import '../games/language/reading_sprint_content.dart';
import '../games/language/sentence_order_content.dart';
import '../games/language/spelling_challenge_content.dart';
import '../games/language/synonym_match_content.dart';
import '../games/language/verbal_analogy_content.dart';
import '../games/language/vocabulary_recall_content.dart';
import '../games/language/word_association_content.dart';
import '../games/language/word_categories_content.dart';
import '../games/language/word_language.dart';
import 'generated/all_content.dart';

/// Authored text for the word and language games, one file per language
/// under `content/<code>/<key>.txt` (generated into `generated/`). English
/// and Vietnamese still read their original constants so their decks do
/// not change; keys missing there come from `content/en` and `content/vi`.
enum ContentKey {
  /// Everyday words, whitespace separated: answers and puzzle words.
  words,

  /// Open-data word list used only to accept what players type.
  valid,
  synonyms,
  antonyms,
  associations,
  sentences,
  gaps,
  sprint,
  inferences,
  definitions,
  spellings,
  grammar,
  categories,
  analogies,
  clues,

  /// Four Groups puzzles in the compact text format.
  groups,

  /// Brevity sentences, one per line, the extra word marked with '*'.
  brevity,

  /// Face-Name given names, one per line.
  names,

  /// Story Recall stories.
  stories,

  /// Detective Logic translations: "English<TAB>translation" per line.
  detective,
}

const _english = {
  ContentKey.synonyms: englishSynonyms,
  ContentKey.antonyms: englishAntonyms,
  ContentKey.associations: englishAssociations,
  ContentKey.sentences: englishSentences,
  ContentKey.gaps: englishGaps,
  ContentKey.sprint: englishPassages,
  ContentKey.inferences: englishInferences,
  ContentKey.definitions: englishDefinitions,
  ContentKey.spellings: englishSpellings,
  ContentKey.grammar: englishGrammar,
  ContentKey.categories: englishCategories,
  ContentKey.analogies: englishAnalogies,
  ContentKey.clues: englishClues,
};

const _vietnamese = {
  ContentKey.synonyms: vietnameseSynonyms,
  ContentKey.antonyms: vietnameseAntonyms,
  ContentKey.associations: vietnameseAssociations,
  ContentKey.sentences: vietnameseSentences,
  ContentKey.gaps: vietnameseGaps,
  ContentKey.sprint: vietnamesePassages,
  ContentKey.inferences: vietnameseInferences,
  ContentKey.definitions: vietnameseDefinitions,
  ContentKey.spellings: vietnameseSpellings,
  ContentKey.grammar: vietnameseGrammar,
  ContentKey.categories: vietnameseCategories,
  ContentKey.analogies: vietnameseAnalogies,
  ContentKey.clues: vietnameseClues,
};

/// The text for [key] in [language], or null when not written yet. English
/// and Vietnamese return their original constant followed by any added
/// text from `content/en` or `content/vi`.
String? contentText(WordLanguage language, ContentKey key) {
  final original = switch (language) {
    WordLanguage.english => _english[key],
    WordLanguage.vietnamese => _vietnamese[key],
    _ => null,
  };
  final added = addedText(language, key);
  if (original == null) return added;
  return added == null ? original : '${original.trimRight()}\n$added';
}

/// Text from `content/<code>/<key>.txt` only (for English and Vietnamese,
/// what was added on top of the original constants).
String? addedText(WordLanguage language, ContentKey key) =>
    generatedContent[language.code]?[key.name];

/// Languages that have every key in [keys].
List<WordLanguage> languagesWith(Iterable<ContentKey> keys) => [
  for (final language in WordLanguage.values)
    if (keys.every((k) => contentText(language, k)?.trim().isNotEmpty ?? false))
      language,
];

/// Parsed items of one content key, per language, parsed on first use.
/// Indexing returns null for a language without that content yet.
final class ContentItems<T> {
  ContentItems(this.key, this.parse);

  final ContentKey key;
  final List<T> Function(String text) parse;
  final _cache = <WordLanguage, List<T>>{};

  List<T>? operator [](WordLanguage language) {
    final hit = _cache[language];
    if (hit != null) return hit;
    final text = contentText(language, key);
    if (text == null || text.trim().isEmpty) return null;
    return _cache[language] = parse(text);
  }

  /// Languages that have this content.
  List<WordLanguage> get languages => languagesWith([key]);

  Iterable<List<T>> get values => languages.map((l) => this[l]!);
}
