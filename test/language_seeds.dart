import 'package:cognivia/games/language/word_language.dart';

/// Seeds per language for deck checks: the full count for English and
/// Vietnamese, a tenth (at least 20) for the other languages so the suite
/// stays fast with 23 content languages.
int seedsFor(WordLanguage language, int base) =>
    language == WordLanguage.english || language == WordLanguage.vietnamese
    ? base
    : (base ~/ 10).clamp(20, base);
