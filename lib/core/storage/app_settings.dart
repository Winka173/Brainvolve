enum AppLanguage { system, english, vietnamese }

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
