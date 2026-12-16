/// Writing systems, which decide how word games cut words into tiles.
enum LanguageScript {
  latin,
  cyrillic,
  thai,
  kana,
  hangul,
  hanzi,
  arabic,
  devanagari,
  bengali,
}

/// Content language for every word and language game. [action] is the
/// replayed first action of language choice games and [name] is stored in
/// word-game sessions, so both must never change for an existing value.
/// English and Vietnamese keep 'e' and 'v'.
enum WordLanguage {
  english('en', 'e', 'English', LanguageScript.latin),
  vietnamese('vi', 'v', 'Tiếng Việt', LanguageScript.latin, compact: true),
  spanish('es', 's', 'Español', LanguageScript.latin),
  portuguese('pt', 'p', 'Português', LanguageScript.latin),
  french('fr', 'f', 'Français', LanguageScript.latin),
  german('de', 'd', 'Deutsch', LanguageScript.latin),
  italian('it', 'i', 'Italiano', LanguageScript.latin),
  dutch('nl', 'n', 'Nederlands', LanguageScript.latin),
  russian('ru', 'r', 'Русский', LanguageScript.cyrillic),
  ukrainian('uk', 'u', 'Українська', LanguageScript.cyrillic),
  polish('pl', 'l', 'Polski', LanguageScript.latin),
  turkish('tr', 't', 'Türkçe', LanguageScript.latin),
  indonesian('id', 'y', 'Bahasa Indonesia', LanguageScript.latin),
  malay('ms', 'm', 'Bahasa Melayu', LanguageScript.latin),
  filipino('fil', 'g', 'Filipino', LanguageScript.latin),
  thai('th', 'h', 'ไทย', LanguageScript.thai, compact: true),
  japanese('ja', 'j', '日本語', LanguageScript.kana, compact: true),
  korean('ko', 'k', '한국어', LanguageScript.hangul, compact: true),
  chinese('zh', 'z', '繁體中文', LanguageScript.hanzi, compact: true),
  arabic('ar', 'a', 'العربية', LanguageScript.arabic),
  urdu('ur', 'o', 'اردو', LanguageScript.arabic),
  hindi('hi', 'w', 'हिन्दी', LanguageScript.devanagari, compact: true),
  bengali('bn', 'b', 'বাংলা', LanguageScript.bengali, compact: true);

  const WordLanguage(
    this.code,
    this.action,
    this.nativeName,
    this.script, {
    this.compact = false,
  });

  /// BCP 47 language code; also the folder name under `content/`.
  final String code;

  /// Replayed first action of language choice games.
  final String action;

  /// The language's own name, shown in pickers.
  final String nativeName;

  final LanguageScript script;

  /// Words are a few tiles long (syllables or syllable blocks), so word
  /// games use the short word lengths first written for Vietnamese.
  final bool compact;

  /// Whether letters have upper and lower case.
  bool get cased => switch (script) {
    LanguageScript.latin || LanguageScript.cyrillic => true,
    _ => false,
  };

  static WordLanguage? fromCode(String code) {
    for (final language in values) {
      if (language.code == code) return language;
    }
    return null;
  }

  /// The language matching an interface language code, if any.
  static WordLanguage? forLanguageCode(String code) => fromCode(code);
}
