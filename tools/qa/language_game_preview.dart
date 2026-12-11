import 'package:cognivia/games/language/synonym_match_screen.dart';
import 'package:cognivia/games/language/antonym_match_screen.dart';
import 'package:cognivia/games/language/word_association_screen.dart';
import 'package:cognivia/games/language/sentence_order_screen.dart';
import 'package:cognivia/games/language/missing_word_screen.dart';
import 'package:cognivia/games/language/reading_sprint_screen.dart';
import 'package:cognivia/games/language/reading_comprehension_screen.dart';
import 'package:cognivia/games/language/vocabulary_recall_screen.dart';
import 'package:cognivia/games/language/spelling_challenge_screen.dart';
import 'package:cognivia/games/language/grammar_fix_screen.dart';
import 'package:cognivia/games/language/word_categories_screen.dart';
import 'package:cognivia/games/language/verbal_analogy_screen.dart';
import 'package:cognivia/games/language/context_clues_screen.dart';

import 'premium_game_preview.dart';

void main() => runPremiumGamePreview(
  configuredGame: const String.fromEnvironment(
    'QA_LANGUAGE_GAME',
    defaultValue: 'LAN03',
  ),
  buildGame: (store, game) => switch (game) {
    'LAN03' => SynonymMatchScreen(initialSeed: 61, store: store),
    'LAN04' => AntonymMatchScreen(initialSeed: 61, store: store),
    'LAN05' => WordAssociationScreen(initialSeed: 61, store: store),
    'LAN06' => SentenceOrderScreen(initialSeed: 61, store: store),
    'LAN07' => MissingWordScreen(initialSeed: 61, store: store),
    'LAN08' => ReadingSprintScreen(initialSeed: 61, store: store),
    'LAN09' => ReadingComprehensionScreen(initialSeed: 61, store: store),
    'LAN10' => VocabularyRecallScreen(initialSeed: 61, store: store),
    'LAN11' => SpellingChallengeScreen(initialSeed: 61, store: store),
    'LAN12' => GrammarFixScreen(initialSeed: 61, store: store),
    'LAN13' => WordCategoriesScreen(initialSeed: 61, store: store),
    'LAN14' => VerbalAnalogyScreen(initialSeed: 61, store: store),
    'LAN15' => ContextCluesScreen(initialSeed: 61, store: store),
    _ => throw ArgumentError.value(
      game,
      'game',
      'Unknown language preview game',
    ),
  },
);
