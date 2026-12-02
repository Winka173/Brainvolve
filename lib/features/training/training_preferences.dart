import '../../core/storage/app_settings.dart';
import '../../games/framework/game_definition.dart';
import '../../l10n/generated/app_localizations.dart';

GameDefinition preferredGame(TrainingGoal goal, TrainingDuration duration) {
  final brief = duration == TrainingDuration.brief;
  return switch (goal) {
    TrainingGoal.none =>
      brief ? GameDefinition.rotation : GameDefinition.memory,
    TrainingGoal.memory => GameDefinition.memory,
    TrainingGoal.attention =>
      brief ? GameDefinition.color : GameDefinition.dual,
    TrainingGoal.logic => brief ? GameDefinition.matrix : GameDefinition.logic,
    TrainingGoal.language => GameDefinition.words,
  };
}

extension LocalizedTrainingGoal on TrainingGoal {
  String label(AppLocalizations copy) => switch (this) {
    TrainingGoal.none => copy.setupNoPreference,
    TrainingGoal.memory => copy.skillMemory,
    TrainingGoal.attention => copy.skillAttention,
    TrainingGoal.logic => copy.skillLogic,
    TrainingGoal.language => copy.skillLanguage,
  };
}

extension LocalizedTrainingDuration on TrainingDuration {
  String label(AppLocalizations copy) => this == TrainingDuration.none
      ? copy.setupNoPreference
      : copy.setupMinutes(minutes);
}
