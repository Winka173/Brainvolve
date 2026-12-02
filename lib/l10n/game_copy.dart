import '../games/framework/game_definition.dart';
import 'generated/app_localizations.dart';

extension LocalizedGameCopy on GameDefinition {
  String title(AppLocalizations copy) => switch (this) {
    GameDefinition.memory => copy.memory,
    GameDefinition.sequence => copy.sequenceTitle,
    GameDefinition.cardMatch => copy.cardMatchTitle,
    GameDefinition.logic => copy.logicTitle,
    GameDefinition.numberSequence => copy.numberSequenceTitle,
    GameDefinition.oddOneOut => copy.oddTitle,
    GameDefinition.sudoku => copy.sudokuTitle,
    GameDefinition.focusTarget => copy.focusTargetTitle,
    GameDefinition.visualSearch => copy.visualSearchTitle,
    GameDefinition.color => copy.colorTitle,
    GameDefinition.addition => copy.addTitle,
    GameDefinition.subtraction => copy.subtractionTitle,
    GameDefinition.multiplication => copy.multiplicationTitle,
    GameDefinition.rotation => copy.rotationTitle,
    GameDefinition.cubeCounting => copy.cubeTitle,
    GameDefinition.reaction => copy.reactionTitle,
    GameDefinition.quickMatch => copy.quickMatchTitle,
    GameDefinition.words => copy.wordTitle,
    GameDefinition.hanoi => copy.hanoiTitle,
    GameDefinition.water => copy.waterTitle,
    GameDefinition.matrix => copy.patternTitle,
    GameDefinition.shapeSequence => copy.shapeSequenceTitle,
    GameDefinition.dual => copy.dualTitle,
    GameDefinition.taskSwitching => copy.taskSwitchingTitle,
    GameDefinition.anagram => copy.anagramTitle,
    GameDefinition.objectRecall => copy.objectRecallTitle,
    GameDefinition.numberRecall => copy.numberRecallTitle,
  };

  String playLabel(AppLocalizations copy) => switch (this) {
    GameDefinition.memory => copy.play,
    GameDefinition.sequence => copy.sequencePlay,
    GameDefinition.cardMatch => copy.cardMatchPlay,
    GameDefinition.logic => copy.logicPlay,
    GameDefinition.numberSequence => copy.numberSequencePlay,
    GameDefinition.oddOneOut => copy.oddPlay,
    GameDefinition.sudoku => copy.sudokuPlay,
    GameDefinition.focusTarget => copy.focusTargetPlay,
    GameDefinition.visualSearch => copy.visualSearchPlay,
    GameDefinition.color => copy.colorPlay,
    GameDefinition.addition => copy.addPlay,
    GameDefinition.subtraction => copy.subtractionPlay,
    GameDefinition.multiplication => copy.multiplicationPlay,
    GameDefinition.rotation => copy.rotationPlay,
    GameDefinition.cubeCounting => copy.cubePlay,
    GameDefinition.reaction => copy.reactionPlay,
    GameDefinition.quickMatch => copy.quickMatchPlay,
    GameDefinition.words => copy.wordPlay,
    GameDefinition.hanoi => copy.hanoiPlay,
    GameDefinition.water => copy.waterPlay,
    GameDefinition.matrix => copy.patternPlay,
    GameDefinition.shapeSequence => copy.shapeSequencePlay,
    GameDefinition.dual => copy.dualPlay,
    GameDefinition.taskSwitching => copy.taskSwitchingPlay,
    GameDefinition.anagram => copy.anagramPlay,
    GameDefinition.objectRecall => copy.objectRecallPlay,
    GameDefinition.numberRecall => copy.numberRecallPlay,
  };
}

extension LocalizedSkillCopy on SkillAxis {
  String label(AppLocalizations copy) => switch (this) {
    SkillAxis.memory => copy.skillMemory,
    SkillAxis.logic => copy.skillLogic,
    SkillAxis.attention => copy.skillAttention,
    SkillAxis.math => copy.skillMath,
    SkillAxis.spatial => copy.skillSpatial,
    SkillAxis.speed => copy.skillSpeed,
    SkillAxis.language => copy.skillLanguage,
    SkillAxis.problemSolving => copy.skillProblemSolving,
    SkillAxis.patterns => copy.skillPatterns,
    SkillAxis.multitasking => copy.skillMultitasking,
  };
}
