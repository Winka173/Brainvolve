enum AppLanguage { system, english, vietnamese }

enum AppAppearance { system, light, dark }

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
  });

  final AppLanguage language;
  final AppAppearance appearance;
  final bool reduceMotion;
  final bool soundEffects;
  final bool highContrast;
  final AppTextSize textSize;

  AppSettings apply(SettingsChange change) => AppSettings(
    language: change.language ?? language,
    appearance: change.appearance ?? appearance,
    reduceMotion: change.reduceMotion ?? reduceMotion,
    soundEffects: change.soundEffects ?? soundEffects,
    highContrast: change.highContrast ?? highContrast,
    textSize: change.textSize ?? textSize,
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
  });

  final AppLanguage? language;
  final AppAppearance? appearance;
  final bool? reduceMotion;
  final bool? soundEffects;
  final bool? highContrast;
  final AppTextSize? textSize;
}

abstract interface class AppSettingsStore {
  Future<AppSettings> readSettings();
  Future<AppSettings> updateSettings(SettingsChange change);
}
