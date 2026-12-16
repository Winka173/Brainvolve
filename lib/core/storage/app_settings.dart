import 'dart:ui' show Locale;

enum AppLanguage {
  system(null, null, null),
  english('en', 'English', null),
  vietnamese('vi', 'Tiếng Việt', null),
  spanish('es', 'Español', null),
  portugueseBrazil('pt', 'Português (Brasil)', 'BR'),
  french('fr', 'Français', null),
  german('de', 'Deutsch', null),
  italian('it', 'Italiano', null),
  dutch('nl', 'Nederlands', null),
  russian('ru', 'Русский', null),
  ukrainian('uk', 'Українська', null),
  polish('pl', 'Polski', null),
  turkish('tr', 'Türkçe', null),
  indonesian('id', 'Bahasa Indonesia', null),
  malay('ms', 'Bahasa Melayu', null),
  filipino('fil', 'Filipino', null),
  thai('th', 'ไทย', null),
  japanese('ja', '日本語', null),
  korean('ko', '한국어', null),
  chineseTraditional('zh', '繁體中文', 'Hant'),
  arabic('ar', 'العربية', null),
  urdu('ur', 'اردو', null),
  hindi('hi', 'हिन्दी', null),
  bengali('bn', 'বাংলা', null);

  const AppLanguage(this.code, this.nativeName, this.variant);

  final String? code;
  final String? nativeName;

  /// Country code (pt-BR) or script (zh-Hant) when the language code alone is not enough.
  final String? variant;

  Locale? get locale {
    final code = this.code;
    if (code == null) return null;
    final variant = this.variant;
    if (variant == null) return Locale(code);
    if (variant.length == 4) {
      return Locale.fromSubtags(languageCode: code, scriptCode: variant);
    }
    return Locale(code, variant);
  }

  static AppLanguage fromLocale(Locale locale) {
    for (final language in values) {
      final candidate = language.locale;
      if (candidate == null) continue;
      if (candidate.languageCode != locale.languageCode) continue;
      if (candidate.scriptCode != null &&
          candidate.scriptCode != locale.scriptCode) {
        continue;
      }
      return language;
    }
    return AppLanguage.english;
  }
}

enum AppAppearance { system, light, dark }

enum TrainingGoal { none, memory, attention, logic, language }

enum TrainingDuration {
  none(0),
  brief(3),
  regular(6),
  extended(10);

  const TrainingDuration(this.minutes);
  final int minutes;
}

enum AppTextSize {
  system(1),
  comfortable(1.15),
  large(1.3);

  const AppTextSize(this.multiplier);

  final double multiplier;
}

final class AppSettings {
  const AppSettings({
    this.language = AppLanguage.system,
    this.appearance = AppAppearance.system,
    this.reduceMotion = false,
    this.soundEffects = false,
    this.highContrast = false,
    this.textSize = AppTextSize.system,
    this.trainingSetupSeen = false,
    this.trainingGoal = TrainingGoal.none,
    this.trainingDuration = TrainingDuration.none,
  });

  final AppLanguage language;
  final AppAppearance appearance;
  final bool reduceMotion;
  final bool soundEffects;
  final bool highContrast;
  final AppTextSize textSize;
  final bool trainingSetupSeen;
  final TrainingGoal trainingGoal;
  final TrainingDuration trainingDuration;

  AppSettings apply(SettingsChange change) => AppSettings(
    language: change.language ?? language,
    appearance: change.appearance ?? appearance,
    reduceMotion: change.reduceMotion ?? reduceMotion,
    soundEffects: change.soundEffects ?? soundEffects,
    highContrast: change.highContrast ?? highContrast,
    textSize: change.textSize ?? textSize,
    trainingSetupSeen: change.trainingSetupSeen ?? trainingSetupSeen,
    trainingGoal: change.trainingGoal ?? trainingGoal,
    trainingDuration: change.trainingDuration ?? trainingDuration,
  );
}

final class SettingsChange {
  const SettingsChange({
    this.language,
    this.appearance,
    this.reduceMotion,
    this.soundEffects,
    this.highContrast,
    this.textSize,
    this.trainingSetupSeen,
    this.trainingGoal,
    this.trainingDuration,
  });

  final AppLanguage? language;
  final AppAppearance? appearance;
  final bool? reduceMotion;
  final bool? soundEffects;
  final bool? highContrast;
  final AppTextSize? textSize;
  final bool? trainingSetupSeen;
  final TrainingGoal? trainingGoal;
  final TrainingDuration? trainingDuration;
}

abstract interface class AppSettingsStore {
  Future<AppSettings> readSettings();
  Future<AppSettings> updateSettings(SettingsChange change);
}
