import '../attention/color_conflict_rules.dart';
import '../attention/focus_target_rules.dart';
import '../attention/visual_search_rules.dart';
import '../language/anagram_rules.dart';
import '../language/word_builder_rules.dart';
import '../logic/logic_grid_rules.dart';
import '../logic/mini_sudoku_rules.dart';
import '../logic/number_sequence_rules.dart';
import '../logic/odd_one_out_rules.dart';
import '../math/multiplication_rush_rules.dart';
import '../math/quick_addition_rules.dart';
import '../math/quick_subtraction_rules.dart';
import '../memory/card_match_rules.dart';
import '../memory/color_recall_rules.dart';
import '../memory/face_name_rules.dart';
import '../memory/flash_memory_rules.dart';
import '../memory/hidden_objects_rules.dart';
import '../memory/memory_path_rules.dart';
import '../memory/number_recall_rules.dart';
import '../memory/memory_grid_rules.dart';
import '../memory/memory_session_store.dart';
import '../memory/sequence_recall_rules.dart';
import '../memory/sound_memory_rules.dart';
import '../memory/story_recall_rules.dart';
import '../memory/word_recall_rules.dart';
import '../memory/dual_memory_rules.dart';
import '../memory/visual_snapshot_rules.dart';
import '../memory/location_recall_rules.dart';
import '../memory/memory_matrix_rules.dart';
import '../memory/n_back_rules.dart';
import '../logic/symbol_sequence_rules.dart';
import '../logic/truth_lies_rules.dart';
import '../logic/constraint_puzzle_rules.dart';
import '../logic/code_breaker_rules.dart';
import '../logic/balance_logic_rules.dart';
import '../logic/order_puzzle_rules.dart';
import '../logic/deduction_cards_rules.dart';
import '../logic/boolean_challenge_rules.dart';
import '../logic/logic_gates_rules.dart';
import '../logic/set_theory_rules.dart';
import '../logic/shape_deduction_rules.dart';
import '../logic/river_crossing_rules.dart';
import '../logic/knights_tour_rules.dart';
import '../logic/domino_logic_rules.dart';
import '../logic/rule_discovery_rules.dart';
import '../logic/detective_logic_rules.dart';
import '../attention/moving_target_rules.dart';
import '../attention/difference_hunt_rules.dart';
import '../attention/symbol_scanner_rules.dart';
import '../attention/focus_shift_rules.dart';
import '../attention/target_counting_rules.dart';
import '../attention/ignore_noise_rules.dart';
import '../attention/selective_attention_rules.dart';
import '../attention/signal_watch_rules.dart';
import '../attention/trail_connect_rules.dart';
import '../attention/peripheral_focus_rules.dart';
import '../attention/visual_filter_rules.dart';
import '../attention/attention_switch_rules.dart';
import '../math/division_master_rules.dart';
import '../math/number_balance_rules.dart';
import '../math/equation_builder_rules.dart';
import '../math/missing_number_rules.dart';
import '../math/math_sprint_rules.dart';
import '../math/fraction_match_rules.dart';
import '../math/percentage_challenge_rules.dart';
import '../math/estimation_rules.dart';
import '../math/number_tower_rules.dart';
import '../math/mental_arithmetic_rules.dart';
import '../math/number_sorting_rules.dart';
import '../math/target_number_rules.dart';
import '../math/prime_hunter_rules.dart';
import '../math/math_matrix_rules.dart';
import '../math/ratio_puzzle_rules.dart';
import '../math/arithmetic_path_rules.dart';
import '../math/financial_math_rules.dart';
import '../spatial/mirror_image_rules.dart';
import '../spatial/paper_folding_rules.dart';
import '../spatial/tangram_rules.dart';
import '../spatial/shape_assembly_rules.dart';
import '../spatial/perspective_match_rules.dart';
import '../spatial/three_d_rotation_rules.dart';
import '../spatial/shadow_match_rules.dart';
import '../spatial/block_construction_rules.dart';
import '../spatial/maze_navigation_rules.dart';
import '../spatial/object_orientation_rules.dart';
import '../spatial/spatial_grid_rules.dart';
import '../spatial/shape_transformation_rules.dart';
import '../spatial/isometric_builder_rules.dart';
import '../speed/color_rush_rules.dart';
import '../speed/rapid_sorting_rules.dart';
import '../speed/symbol_sprint_rules.dart';
import '../speed/flash_compare_rules.dart';
import '../speed/speed_decision_rules.dart';
import '../speed/number_rush_rules.dart';
import '../speed/direction_rush_rules.dart';
import '../speed/reflex_switch_rules.dart';
import '../patterns/color_pattern_rules.dart';
import '../patterns/rhythm_pattern_rules.dart';
import '../patterns/symmetry_rules.dart';
import '../patterns/pattern_completion_rules.dart';
import '../patterns/mosaic_match_rules.dart';
import '../patterns/fractal_pattern_rules.dart';
import '../patterns/tile_pattern_rules.dart';
import '../patterns/visual_analogy_rules.dart';
import '../patterns/grid_transformation_rules.dart';
import '../patterns/hidden_rule_rules.dart';
import '../patterns/pattern_sorting_rules.dart';
import '../patterns/sequence_evolution_rules.dart';
import '../patterns/multi_attribute_rules.dart';
import '../problem_solving/pipe_connect_rules.dart';
import '../problem_solving/flow_network_rules.dart';
import '../problem_solving/sokoban_rules.dart';
import '../problem_solving/unblock_rules.dart';
import '../problem_solving/resource_planner_rules.dart';
import '../problem_solving/route_optimizer_rules.dart';
import '../problem_solving/bridge_builder_rules.dart';
import '../problem_solving/circuit_puzzle_rules.dart';
import '../problem_solving/sliding_puzzle_rules.dart';
import '../problem_solving/traffic_control_rules.dart';
import '../problem_solving/gear_puzzle_rules.dart';
import '../problem_solving/chain_reaction_rules.dart';
import '../problem_solving/limited_moves_rules.dart';
import '../multitasking/split_attention_rules.dart';
import '../multitasking/air_traffic_rules.dart';
import '../multitasking/train_dispatcher_rules.dart';
import '../multitasking/kitchen_manager_rules.dart';
import '../multitasking/dual_arithmetic_rules.dart';
import '../multitasking/signal_manager_rules.dart';
import '../multitasking/memory_reaction_rules.dart';
import '../multitasking/control_center_rules.dart';
import '../language/synonym_match_rules.dart';
import '../language/antonym_match_rules.dart';
import '../language/word_association_rules.dart';
import '../language/sentence_order_rules.dart';
import '../language/missing_word_rules.dart';
import '../language/reading_sprint_rules.dart';
import '../language/reading_comprehension_rules.dart';
import '../language/vocabulary_recall_rules.dart';
import '../language/spelling_challenge_rules.dart';
import '../language/grammar_fix_rules.dart';
import '../language/word_categories_rules.dart';
import '../language/verbal_analogy_rules.dart';
import '../language/context_clues_rules.dart';
import '../memory/symbol_recall_rules.dart';
import '../memory/object_recall_rules.dart';
import '../memory/reverse_sequence_rules.dart';
import '../multitasking/dual_task_rules.dart';
import '../multitasking/task_switching_rules.dart';
import '../patterns/pattern_matrix_rules.dart';
import '../patterns/shape_sequence_rules.dart';
import '../problem_solving/tower_hanoi_rules.dart';
import '../problem_solving/water_sort_rules.dart';
import '../spatial/cube_counting_rules.dart';
import '../spatial/mental_rotation_rules.dart';
import '../speed/quick_match_rules.dart';
import '../speed/reaction_tap_rules.dart';
import '../language/word_grid_rules.dart';
import '../language/word_guess_rules.dart';
import '../language/four_groups_rules.dart';
import '../language/brevity_rules.dart';
import '../language/word_ladder_rules.dart';
import '../language/letter_hive_rules.dart';
import '../language/mini_crossword_rules.dart';
import '../language/theme_search_rules.dart';

enum SkillAxis {
  memory,
  logic,
  attention,
  math,
  spatial,
  speed,
  language,
  problemSolving,
  patterns,
  multitasking,
}

enum GameAccess { free, premium }

/// Every mode in the product spec. [available] marks modes the app can run
/// today; [GameDefinition.compatibleWith] is the design matrix.
enum GameMode {
  dailyTraining(available: true),
  quickTraining(available: true),
  deepTraining(available: true),
  skillFocus(available: true),
  freePlay(available: true),
  endless(available: true),
  zen(available: true),
  timeAttack(available: true),
  dailyChallenge(available: true),
  weeklyChallenge(available: true),
  brainMarathon(available: true),
  personalBest(available: true),
  assessment(available: true),
  campaign(available: true),
  practice(available: true),
  localDuel(available: true);

  const GameMode({this.available = false});

  final bool available;
}

enum GameInput { touch, pointer, keyboard, text }

enum GameCue { position, icon, glyph, number, word, shape, color, audio }

const _buttonInput = {GameInput.touch, GameInput.pointer, GameInput.keyboard};

enum GameDefinition {
  memory(
    MemorySession.gameId,
    access: GameAccess.free,
    primary: SkillAxis.memory,
    secondary: {SkillAxis.spatial},
    generatorVersion: MemoryBoard.generatorVersion,
    scoreVersion: MemoryRoundResult.scoreVersion,
    cues: {GameCue.position, GameCue.shape},
  ),
  sequence(
    SequenceDeck.gameId,
    access: GameAccess.free,
    primary: SkillAxis.memory,
    secondary: {SkillAxis.attention},
    generatorVersion: SequenceDeck.generatorVersion,
    scoreVersion: SequenceRun.scoreVersion,
    cues: {GameCue.number},
    dailyTraining: false,
  ),
  cardMatch(
    CardMatchDeck.gameId,
    access: GameAccess.free,
    primary: SkillAxis.memory,
    secondary: {SkillAxis.spatial},
    generatorVersion: CardMatchDeck.generatorVersion,
    scoreVersion: CardMatchRun.scoreVersion,
    cues: {GameCue.position, GameCue.icon},
    dailyTraining: false,
  ),
  logic(
    LogicPuzzle.gameId,
    access: GameAccess.free,
    primary: SkillAxis.logic,
    secondary: {SkillAxis.problemSolving},
    generatorVersion: LogicPuzzle.generatorVersion,
    scoreVersion: LogicPuzzle.scoreVersion,
    cues: {GameCue.word, GameCue.position},
  ),
  numberSequence(
    NumberSequenceDeck.gameId,
    access: GameAccess.free,
    primary: SkillAxis.logic,
    secondary: {SkillAxis.math, SkillAxis.patterns},
    generatorVersion: NumberSequenceDeck.generatorVersion,
    scoreVersion: NumberSequenceRun.scoreVersion,
    cues: {GameCue.number, GameCue.word},
    dailyTraining: false,
  ),
  oddOneOut(
    OddOneOutDeck.gameId,
    access: GameAccess.free,
    primary: SkillAxis.logic,
    secondary: {SkillAxis.attention, SkillAxis.patterns},
    generatorVersion: OddOneOutDeck.generatorVersion,
    scoreVersion: OddOneOutRun.scoreVersion,
    cues: {GameCue.number, GameCue.shape},
    dailyTraining: false,
  ),
  sudoku(
    SudokuPuzzle.gameId,
    access: GameAccess.free,
    primary: SkillAxis.logic,
    secondary: {SkillAxis.problemSolving, SkillAxis.attention},
    generatorVersion: SudokuPuzzle.generatorVersion,
    scoreVersion: SudokuRun.scoreVersion,
    cues: {GameCue.number, GameCue.position},
    dailyTraining: false,
  ),
  focusTarget(
    FocusTargetDeck.gameId,
    access: GameAccess.free,
    primary: SkillAxis.attention,
    secondary: {SkillAxis.patterns},
    generatorVersion: FocusTargetDeck.generatorVersion,
    scoreVersion: FocusTargetRun.scoreVersion,
    cues: {GameCue.shape, GameCue.position, GameCue.number},
    dailyTraining: false,
  ),
  color(
    ColorConflictDeck.gameId,
    access: GameAccess.free,
    primary: SkillAxis.attention,
    secondary: {SkillAxis.speed},
    generatorVersion: ColorConflictDeck.generatorVersion,
    scoreVersion: ColorConflictRun.scoreVersion,
    cues: {GameCue.word, GameCue.color, GameCue.shape},
    timedScored: true,
  ),
  visualSearch(
    VisualSearchDeck.gameId,
    access: GameAccess.free,
    primary: SkillAxis.attention,
    secondary: {SkillAxis.spatial},
    generatorVersion: VisualSearchDeck.generatorVersion,
    scoreVersion: VisualSearchRun.scoreVersion,
    cues: {GameCue.shape, GameCue.position},
    dailyTraining: false,
  ),
  addition(
    AdditionDeck.gameId,
    access: GameAccess.free,
    primary: SkillAxis.math,
    generatorVersion: AdditionDeck.generatorVersion,
    scoreVersion: AdditionRun.scoreVersion,
    cues: {GameCue.number},
    inputs: {..._buttonInput, GameInput.text},
  ),
  subtraction(
    SubtractionDeck.gameId,
    access: GameAccess.free,
    primary: SkillAxis.math,
    generatorVersion: SubtractionDeck.generatorVersion,
    scoreVersion: SubtractionRun.scoreVersion,
    cues: {GameCue.number},
    dailyTraining: false,
  ),
  multiplication(
    MultiplicationDeck.gameId,
    access: GameAccess.free,
    primary: SkillAxis.math,
    secondary: {SkillAxis.speed},
    generatorVersion: MultiplicationDeck.generatorVersion,
    scoreVersion: MultiplicationRun.scoreVersion,
    cues: {GameCue.number},
    inputs: {..._buttonInput, GameInput.text},
    dailyTraining: false,
  ),
  rotation(
    RotationPuzzle.gameId,
    access: GameAccess.free,
    primary: SkillAxis.spatial,
    secondary: {SkillAxis.patterns},
    generatorVersion: RotationPuzzle.generatorVersion,
    scoreVersion: RotationRun.scoreVersion,
    cues: {GameCue.position, GameCue.shape},
  ),
  cubeCounting(
    CubeCountingDeck.gameId,
    access: GameAccess.free,
    primary: SkillAxis.spatial,
    secondary: {SkillAxis.math, SkillAxis.problemSolving},
    generatorVersion: CubeCountingDeck.generatorVersion,
    scoreVersion: CubeCountingRun.scoreVersion,
    cues: {GameCue.shape, GameCue.position, GameCue.number},
    dailyTraining: false,
  ),
  reaction(
    ReactionPlan.gameId,
    access: GameAccess.free,
    primary: SkillAxis.speed,
    secondary: {SkillAxis.attention},
    generatorVersion: ReactionPlan.generatorVersion,
    scoreVersion: ReactionRun.scoreVersion,
    cues: {GameCue.word, GameCue.icon},
    untimedScored: false,
    timedScored: true,
  ),
  quickMatch(
    QuickMatchDeck.gameId,
    access: GameAccess.free,
    primary: SkillAxis.speed,
    secondary: {SkillAxis.attention},
    generatorVersion: QuickMatchDeck.generatorVersion,
    scoreVersion: QuickMatchRun.scoreVersion,
    cues: {GameCue.icon},
    dailyTraining: false,
  ),
  words(
    WordBoard.gameId,
    access: GameAccess.free,
    primary: SkillAxis.language,
    secondary: {SkillAxis.problemSolving},
    generatorVersion: WordBoard.generatorVersion,
    scoreVersion: WordRun.scoreVersion,
    cues: {GameCue.glyph, GameCue.word},
    authoredContent: true,
  ),
  hanoi(
    HanoiPuzzle.gameId,
    access: GameAccess.free,
    primary: SkillAxis.problemSolving,
    secondary: {SkillAxis.logic, SkillAxis.spatial},
    generatorVersion: HanoiPuzzle.generatorVersion,
    scoreVersion: HanoiRun.scoreVersion,
    cues: {GameCue.shape, GameCue.position, GameCue.number},
    dailyTraining: false,
  ),
  water(
    WaterPuzzle.gameId,
    access: GameAccess.free,
    primary: SkillAxis.problemSolving,
    secondary: {SkillAxis.logic},
    generatorVersion: WaterPuzzle.generatorVersion,
    scoreVersion: WaterRun.scoreVersion,
    cues: {GameCue.color, GameCue.shape, GameCue.position},
  ),
  matrix(
    PatternPuzzle.gameId,
    access: GameAccess.free,
    primary: SkillAxis.patterns,
    secondary: {SkillAxis.logic},
    generatorVersion: PatternPuzzle.generatorVersion,
    scoreVersion: PatternRun.scoreVersion,
    cues: {GameCue.shape, GameCue.position, GameCue.number},
  ),
  shapeSequence(
    ShapeSequenceDeck.gameId,
    access: GameAccess.free,
    primary: SkillAxis.patterns,
    secondary: {SkillAxis.logic, SkillAxis.spatial},
    generatorVersion: ShapeSequenceDeck.generatorVersion,
    scoreVersion: ShapeSequenceRun.scoreVersion,
    cues: {GameCue.shape, GameCue.position, GameCue.number},
    dailyTraining: false,
  ),
  dual(
    DualRun.gameId,
    access: GameAccess.free,
    primary: SkillAxis.multitasking,
    secondary: {SkillAxis.attention, SkillAxis.spatial, SkillAxis.math},
    generatorVersion: DualRun.generatorVersion,
    scoreVersion: DualRun.scoreVersion,
    cues: {GameCue.position, GameCue.shape, GameCue.number},
    timedScored: true,
  ),
  taskSwitching(
    SwitchingDeck.gameId,
    access: GameAccess.free,
    primary: SkillAxis.multitasking,
    secondary: {SkillAxis.attention, SkillAxis.math},
    generatorVersion: SwitchingDeck.generatorVersion,
    scoreVersion: SwitchingRun.scoreVersion,
    cues: {GameCue.number, GameCue.word},
    dailyTraining: false,
  ),
  anagram(
    AnagramDeck.gameId,
    access: GameAccess.free,
    primary: SkillAxis.language,
    secondary: {SkillAxis.logic},
    generatorVersion: AnagramDeck.generatorVersion,
    scoreVersion: AnagramRun.scoreVersion,
    cues: {GameCue.glyph, GameCue.word},
    dailyTraining: false,
    authoredContent: true,
  ),
  objectRecall(
    ObjectRecallDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.memory,
    secondary: {SkillAxis.attention, SkillAxis.spatial},
    generatorVersion: ObjectRecallDeck.generatorVersion,
    scoreVersion: ObjectRecallRun.scoreVersion,
    cues: {GameCue.shape, GameCue.icon},
    dailyTraining: false,
  ),
  numberRecall(
    NumberRecallDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.memory,
    secondary: {SkillAxis.attention},
    generatorVersion: NumberRecallDeck.generatorVersion,
    scoreVersion: NumberRecallRun.scoreVersion,
    cues: {GameCue.number, GameCue.position},
    inputs: {..._buttonInput, GameInput.text},
    dailyTraining: false,
  ),
  colorRecall(
    ColorRecallDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.memory,
    secondary: {SkillAxis.attention, SkillAxis.patterns},
    generatorVersion: ColorRecallDeck.generatorVersion,
    scoreVersion: ColorRecallRun.scoreVersion,
    cues: {GameCue.color, GameCue.shape, GameCue.word},
    dailyTraining: false,
  ),
  faceName(
    FaceNameDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.memory,
    secondary: {SkillAxis.language, SkillAxis.attention},
    generatorVersion: FaceNameDeck.generatorVersion,
    scoreVersion: FaceNameRun.scoreVersion,
    cues: {GameCue.icon, GameCue.word},
    dailyTraining: false,
  ),
  soundMemory(
    SoundMemoryDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.memory,
    secondary: {SkillAxis.attention, SkillAxis.patterns},
    generatorVersion: SoundMemoryDeck.generatorVersion,
    scoreVersion: SoundMemoryRun.scoreVersion,
    cues: {GameCue.audio, GameCue.number, GameCue.shape},
    dailyTraining: false,
  ),
  memoryPath(
    MemoryPathDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.memory,
    secondary: {SkillAxis.spatial, SkillAxis.attention},
    generatorVersion: MemoryPathDeck.generatorVersion,
    scoreVersion: MemoryPathRun.scoreVersion,
    cues: {GameCue.position, GameCue.number, GameCue.icon},
    dailyTraining: false,
  ),
  hiddenObjects(
    HiddenObjectsDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.memory,
    secondary: {SkillAxis.spatial, SkillAxis.attention},
    generatorVersion: HiddenObjectsDeck.generatorVersion,
    scoreVersion: HiddenObjectsRun.scoreVersion,
    cues: {GameCue.position, GameCue.shape, GameCue.icon},
    dailyTraining: false,
  ),
  flashMemory(
    FlashMemoryDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.memory,
    secondary: {SkillAxis.attention, SkillAxis.patterns},
    generatorVersion: FlashMemoryDeck.generatorVersion,
    scoreVersion: FlashMemoryRun.scoreVersion,
    cues: {GameCue.icon, GameCue.word, GameCue.number},
    dailyTraining: false,
  ),
  reverseSequence(
    ReverseSequenceDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.memory,
    secondary: {SkillAxis.attention, SkillAxis.multitasking},
    generatorVersion: ReverseSequenceDeck.generatorVersion,
    scoreVersion: ReverseSequenceRun.scoreVersion,
    cues: {GameCue.number, GameCue.position},
    dailyTraining: false,
  ),
  symbolRecall(
    SymbolRecallDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.memory,
    secondary: {SkillAxis.attention, SkillAxis.spatial},
    generatorVersion: SymbolRecallDeck.generatorVersion,
    scoreVersion: SymbolRecallRun.scoreVersion,
    cues: {GameCue.shape, GameCue.glyph},
    dailyTraining: false,
  ),
  storyRecall(
    StoryRecallDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.memory,
    secondary: {SkillAxis.language, SkillAxis.attention},
    generatorVersion: StoryRecallDeck.generatorVersion,
    scoreVersion: StoryRecallRun.scoreVersion,
    cues: {GameCue.word},
    dailyTraining: false,
    authoredContent: true,
  ),
  wordRecall(
    WordRecallDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.memory,
    secondary: {SkillAxis.language, SkillAxis.attention},
    generatorVersion: WordRecallDeck.generatorVersion,
    scoreVersion: WordRecallRun.scoreVersion,
    cues: {GameCue.word},
    dailyTraining: false,
  ),
  dualMemory(
    DualMemoryDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.memory,
    secondary: {SkillAxis.attention, SkillAxis.spatial},
    generatorVersion: DualMemoryDeck.generatorVersion,
    scoreVersion: DualMemoryRun.scoreVersion,
    cues: {GameCue.shape, GameCue.number},
    dailyTraining: false,
  ),
  visualSnapshot(
    VisualSnapshotDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.memory,
    secondary: {SkillAxis.attention, SkillAxis.spatial},
    generatorVersion: VisualSnapshotDeck.generatorVersion,
    scoreVersion: VisualSnapshotRun.scoreVersion,
    cues: {GameCue.icon, GameCue.position, GameCue.shape},
    dailyTraining: false,
  ),
  locationRecall(
    LocationRecallDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.memory,
    secondary: {SkillAxis.attention, SkillAxis.spatial},
    generatorVersion: LocationRecallDeck.generatorVersion,
    scoreVersion: LocationRecallRun.scoreVersion,
    cues: {GameCue.icon, GameCue.position},
    dailyTraining: false,
  ),
  memoryMatrix(
    MemoryMatrixDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.memory,
    secondary: {SkillAxis.attention, SkillAxis.spatial},
    generatorVersion: MemoryMatrixDeck.generatorVersion,
    scoreVersion: MemoryMatrixRun.scoreVersion,
    cues: {GameCue.shape, GameCue.position, GameCue.glyph},
    dailyTraining: false,
  ),
  nBack(
    NBackDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.memory,
    secondary: {SkillAxis.attention, SkillAxis.spatial},
    generatorVersion: NBackDeck.generatorVersion,
    scoreVersion: NBackRun.scoreVersion,
    cues: {GameCue.shape, GameCue.position},
    dailyTraining: false,
  ),
  symbolSequence(
    SymbolSequenceDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.logic,
    secondary: {SkillAxis.patterns, SkillAxis.spatial},
    generatorVersion: SymbolSequenceDeck.generatorVersion,
    scoreVersion: SymbolSequenceRun.scoreVersion,
    cues: {GameCue.shape, GameCue.position, GameCue.glyph},
    dailyTraining: false,
  ),
  truthLies(
    TruthLiesDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.logic,
    secondary: {SkillAxis.language, SkillAxis.problemSolving},
    generatorVersion: TruthLiesDeck.generatorVersion,
    scoreVersion: TruthLiesRun.scoreVersion,
    cues: {GameCue.word},
    dailyTraining: false,
  ),
  constraintPuzzle(
    ConstraintPuzzleDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.logic,
    secondary: {SkillAxis.spatial, SkillAxis.problemSolving},
    generatorVersion: ConstraintPuzzleDeck.generatorVersion,
    scoreVersion: ConstraintPuzzleRun.scoreVersion,
    cues: {GameCue.word, GameCue.position},
    dailyTraining: false,
  ),
  codeBreaker(
    CodeBreakerDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.logic,
    secondary: {SkillAxis.attention, SkillAxis.problemSolving},
    generatorVersion: CodeBreakerDeck.generatorVersion,
    scoreVersion: CodeBreakerRun.scoreVersion,
    cues: {GameCue.glyph, GameCue.position},
    dailyTraining: false,
  ),
  balanceLogic(
    BalanceLogicDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.logic,
    secondary: {SkillAxis.math, SkillAxis.problemSolving},
    generatorVersion: BalanceLogicDeck.generatorVersion,
    scoreVersion: BalanceLogicRun.scoreVersion,
    cues: {GameCue.glyph, GameCue.number},
    dailyTraining: false,
  ),
  orderPuzzle(
    OrderPuzzleDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.logic,
    secondary: {SkillAxis.spatial, SkillAxis.problemSolving},
    generatorVersion: OrderPuzzleDeck.generatorVersion,
    scoreVersion: OrderPuzzleRun.scoreVersion,
    cues: {GameCue.word, GameCue.position},
    dailyTraining: false,
  ),
  deductionCards(
    DeductionCardsDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.logic,
    secondary: {SkillAxis.attention, SkillAxis.problemSolving},
    generatorVersion: DeductionCardsDeck.generatorVersion,
    scoreVersion: DeductionCardsRun.scoreVersion,
    cues: {GameCue.word, GameCue.shape, GameCue.glyph},
    dailyTraining: false,
  ),
  booleanChallenge(
    BooleanChallengeDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.logic,
    secondary: {SkillAxis.attention, SkillAxis.problemSolving},
    generatorVersion: BooleanChallengeDeck.generatorVersion,
    scoreVersion: BooleanChallengeRun.scoreVersion,
    cues: {GameCue.word},
    dailyTraining: false,
  ),
  logicGates(
    LogicGatesDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.logic,
    secondary: {SkillAxis.attention, SkillAxis.problemSolving},
    generatorVersion: LogicGatesDeck.generatorVersion,
    scoreVersion: LogicGatesRun.scoreVersion,
    cues: {GameCue.word, GameCue.position},
    dailyTraining: false,
  ),
  setTheory(
    SetTheoryDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.logic,
    secondary: {SkillAxis.attention, SkillAxis.problemSolving},
    generatorVersion: SetTheoryDeck.generatorVersion,
    scoreVersion: SetTheoryRun.scoreVersion,
    cues: {GameCue.word, GameCue.number},
    dailyTraining: false,
  ),
  shapeDeduction(
    ShapeDeductionDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.logic,
    secondary: {SkillAxis.attention, SkillAxis.problemSolving},
    generatorVersion: ShapeDeductionDeck.generatorVersion,
    scoreVersion: ShapeDeductionRun.scoreVersion,
    cues: {GameCue.word, GameCue.shape, GameCue.number},
    dailyTraining: false,
  ),
  riverCrossing(
    RiverCrossingDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.logic,
    secondary: {SkillAxis.attention, SkillAxis.problemSolving},
    generatorVersion: RiverCrossingDeck.generatorVersion,
    scoreVersion: RiverCrossingRun.scoreVersion,
    cues: {GameCue.word, GameCue.position},
    dailyTraining: false,
  ),
  knightsTour(
    KnightsTourDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.logic,
    secondary: {SkillAxis.attention, SkillAxis.problemSolving},
    generatorVersion: KnightsTourDeck.generatorVersion,
    scoreVersion: KnightsTourRun.scoreVersion,
    cues: {GameCue.position, GameCue.shape},
    dailyTraining: false,
  ),
  dominoLogic(
    DominoLogicDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.logic,
    secondary: {SkillAxis.attention, SkillAxis.problemSolving},
    generatorVersion: DominoLogicDeck.generatorVersion,
    scoreVersion: DominoLogicRun.scoreVersion,
    cues: {GameCue.number, GameCue.position, GameCue.shape},
    dailyTraining: false,
  ),
  ruleDiscovery(
    RuleDiscoveryDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.logic,
    secondary: {SkillAxis.attention, SkillAxis.problemSolving},
    generatorVersion: RuleDiscoveryDeck.generatorVersion,
    scoreVersion: RuleDiscoveryRun.scoreVersion,
    cues: {GameCue.word, GameCue.shape, GameCue.number},
    dailyTraining: false,
  ),
  detectiveLogic(
    DetectiveLogicDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.logic,
    secondary: {SkillAxis.attention, SkillAxis.problemSolving},
    generatorVersion: DetectiveLogicDeck.generatorVersion,
    scoreVersion: DetectiveLogicRun.scoreVersion,
    cues: {GameCue.word},
    dailyTraining: false,
    authoredContent: true,
  ),
  movingTarget(
    MovingTargetDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.attention,
    secondary: {SkillAxis.memory, SkillAxis.spatial},
    generatorVersion: MovingTargetDeck.generatorVersion,
    scoreVersion: MovingTargetRun.scoreVersion,
    cues: {GameCue.position, GameCue.icon},
    dailyTraining: false,
    timedScored: true,
  ),
  differenceHunt(
    DifferenceHuntDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.attention,
    secondary: {SkillAxis.spatial, SkillAxis.patterns},
    generatorVersion: DifferenceHuntDeck.generatorVersion,
    scoreVersion: DifferenceHuntRun.scoreVersion,
    cues: {GameCue.position, GameCue.shape},
    dailyTraining: false,
  ),
  symbolScanner(
    SymbolScannerDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.attention,
    secondary: {SkillAxis.spatial, SkillAxis.patterns},
    generatorVersion: SymbolScannerDeck.generatorVersion,
    scoreVersion: SymbolScannerRun.scoreVersion,
    cues: {GameCue.glyph},
    dailyTraining: false,
    timedScored: true,
  ),
  focusShift(
    FocusShiftDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.attention,
    secondary: {SkillAxis.spatial, SkillAxis.patterns},
    generatorVersion: FocusShiftDeck.generatorVersion,
    scoreVersion: FocusShiftRun.scoreVersion,
    cues: {GameCue.shape, GameCue.word, GameCue.number},
    dailyTraining: false,
  ),
  targetCounting(
    TargetCountingDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.attention,
    secondary: {SkillAxis.spatial, SkillAxis.patterns},
    generatorVersion: TargetCountingDeck.generatorVersion,
    scoreVersion: TargetCountingRun.scoreVersion,
    cues: {GameCue.shape, GameCue.number, GameCue.position},
    dailyTraining: false,
    timedScored: true,
  ),
  ignoreNoise(
    IgnoreNoiseDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.attention,
    secondary: {SkillAxis.spatial, SkillAxis.patterns},
    generatorVersion: IgnoreNoiseDeck.generatorVersion,
    scoreVersion: IgnoreNoiseRun.scoreVersion,
    cues: {GameCue.shape, GameCue.position},
    dailyTraining: false,
    timedScored: true,
  ),
  selectiveAttention(
    SelectiveAttentionDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.attention,
    secondary: {SkillAxis.spatial, SkillAxis.patterns},
    generatorVersion: SelectiveAttentionDeck.generatorVersion,
    scoreVersion: SelectiveAttentionRun.scoreVersion,
    cues: {GameCue.shape, GameCue.position},
    dailyTraining: false,
    timedScored: true,
  ),
  signalWatch(
    SignalWatchDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.attention,
    secondary: {SkillAxis.spatial, SkillAxis.patterns},
    generatorVersion: SignalWatchDeck.generatorVersion,
    scoreVersion: SignalWatchRun.scoreVersion,
    cues: {GameCue.shape, GameCue.position},
    dailyTraining: false,
    timedScored: true,
  ),
  trailConnect(
    TrailConnectDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.attention,
    secondary: {SkillAxis.spatial, SkillAxis.patterns},
    generatorVersion: TrailConnectDeck.generatorVersion,
    scoreVersion: TrailConnectRun.scoreVersion,
    cues: {GameCue.number, GameCue.word, GameCue.position},
    dailyTraining: false,
  ),
  peripheralFocus(
    PeripheralFocusDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.attention,
    secondary: {SkillAxis.spatial, SkillAxis.patterns},
    generatorVersion: PeripheralFocusDeck.generatorVersion,
    scoreVersion: PeripheralFocusRun.scoreVersion,
    cues: {GameCue.shape, GameCue.position},
    dailyTraining: false,
    timedScored: true,
  ),
  visualFilter(
    VisualFilterDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.attention,
    secondary: {SkillAxis.spatial, SkillAxis.patterns},
    generatorVersion: VisualFilterDeck.generatorVersion,
    scoreVersion: VisualFilterRun.scoreVersion,
    cues: {GameCue.shape, GameCue.number, GameCue.position},
    dailyTraining: false,
  ),
  attentionSwitch(
    AttentionSwitchDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.attention,
    secondary: {SkillAxis.spatial, SkillAxis.patterns},
    generatorVersion: AttentionSwitchDeck.generatorVersion,
    scoreVersion: AttentionSwitchRun.scoreVersion,
    cues: {GameCue.shape, GameCue.position, GameCue.number},
    dailyTraining: false,
    timedScored: true,
  ),
  divisionMaster(
    DivisionMasterDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.math,
    secondary: {SkillAxis.logic},
    generatorVersion: DivisionMasterDeck.generatorVersion,
    scoreVersion: DivisionMasterRun.scoreVersion,
    cues: {GameCue.number},
    dailyTraining: false,
  ),
  numberBalance(
    NumberBalanceDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.math,
    secondary: {SkillAxis.logic},
    generatorVersion: NumberBalanceDeck.generatorVersion,
    scoreVersion: NumberBalanceRun.scoreVersion,
    cues: {GameCue.number, GameCue.position},
    dailyTraining: false,
  ),
  equationBuilder(
    EquationBuilderDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.math,
    secondary: {SkillAxis.logic},
    generatorVersion: EquationBuilderDeck.generatorVersion,
    scoreVersion: EquationBuilderRun.scoreVersion,
    cues: {GameCue.number, GameCue.glyph, GameCue.position},
    dailyTraining: false,
  ),
  missingNumber(
    MissingNumberDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.math,
    secondary: {SkillAxis.logic},
    generatorVersion: MissingNumberDeck.generatorVersion,
    scoreVersion: MissingNumberRun.scoreVersion,
    cues: {GameCue.number, GameCue.glyph},
    dailyTraining: false,
  ),
  mathSprint(
    MathSprintDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.math,
    secondary: {SkillAxis.speed},
    generatorVersion: MathSprintDeck.generatorVersion,
    scoreVersion: MathSprintRun.scoreVersion,
    cues: {GameCue.number, GameCue.glyph},
    dailyTraining: false,
    timedScored: true,
  ),
  fractionMatch(
    FractionMatchDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.math,
    secondary: {SkillAxis.logic},
    generatorVersion: FractionMatchDeck.generatorVersion,
    scoreVersion: FractionMatchRun.scoreVersion,
    cues: {GameCue.number, GameCue.shape},
    dailyTraining: false,
  ),
  percentageChallenge(
    PercentageChallengeDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.math,
    secondary: {SkillAxis.logic},
    generatorVersion: PercentageChallengeDeck.generatorVersion,
    scoreVersion: PercentageChallengeRun.scoreVersion,
    cues: {GameCue.number, GameCue.glyph},
    dailyTraining: false,
  ),
  estimation(
    EstimationDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.math,
    secondary: {SkillAxis.logic},
    generatorVersion: EstimationDeck.generatorVersion,
    scoreVersion: EstimationRun.scoreVersion,
    cues: {GameCue.number, GameCue.glyph},
    dailyTraining: false,
  ),
  numberTower(
    NumberTowerDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.math,
    secondary: {SkillAxis.logic},
    generatorVersion: NumberTowerDeck.generatorVersion,
    scoreVersion: NumberTowerRun.scoreVersion,
    cues: {GameCue.number, GameCue.position},
    dailyTraining: false,
  ),
  mentalArithmetic(
    MentalArithmeticDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.math,
    secondary: {SkillAxis.logic},
    generatorVersion: MentalArithmeticDeck.generatorVersion,
    scoreVersion: MentalArithmeticRun.scoreVersion,
    cues: {GameCue.number, GameCue.glyph},
    dailyTraining: false,
  ),
  numberSorting(
    NumberSortingDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.math,
    secondary: {SkillAxis.logic},
    generatorVersion: NumberSortingDeck.generatorVersion,
    scoreVersion: NumberSortingRun.scoreVersion,
    cues: {GameCue.number},
    dailyTraining: false,
  ),
  targetNumber(
    TargetNumberDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.math,
    secondary: {SkillAxis.logic},
    generatorVersion: TargetNumberDeck.generatorVersion,
    scoreVersion: TargetNumberRun.scoreVersion,
    cues: {GameCue.number, GameCue.glyph},
    dailyTraining: false,
  ),
  primeHunter(
    PrimeHunterDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.math,
    secondary: {SkillAxis.logic},
    generatorVersion: PrimeHunterDeck.generatorVersion,
    scoreVersion: PrimeHunterRun.scoreVersion,
    cues: {GameCue.number},
    dailyTraining: false,
  ),
  mathMatrix(
    MathMatrixDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.math,
    secondary: {SkillAxis.logic},
    generatorVersion: MathMatrixDeck.generatorVersion,
    scoreVersion: MathMatrixRun.scoreVersion,
    cues: {GameCue.number, GameCue.position},
    dailyTraining: false,
  ),
  ratioPuzzle(
    RatioPuzzleDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.math,
    secondary: {SkillAxis.logic},
    generatorVersion: RatioPuzzleDeck.generatorVersion,
    scoreVersion: RatioPuzzleRun.scoreVersion,
    cues: {GameCue.number, GameCue.glyph},
    dailyTraining: false,
  ),
  arithmeticPath(
    ArithmeticPathDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.math,
    secondary: {SkillAxis.logic},
    generatorVersion: ArithmeticPathDeck.generatorVersion,
    scoreVersion: ArithmeticPathRun.scoreVersion,
    cues: {GameCue.number, GameCue.position},
    dailyTraining: false,
  ),
  financialMath(
    FinancialMathDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.math,
    secondary: {SkillAxis.logic},
    generatorVersion: FinancialMathDeck.generatorVersion,
    scoreVersion: FinancialMathRun.scoreVersion,
    cues: {GameCue.number, GameCue.glyph},
    dailyTraining: false,
  ),
  mirrorImage(
    MirrorImageDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.spatial,
    secondary: {SkillAxis.logic},
    generatorVersion: MirrorImageDeck.generatorVersion,
    scoreVersion: MirrorImageRun.scoreVersion,
    cues: {GameCue.shape, GameCue.position},
    dailyTraining: false,
  ),
  paperFolding(
    PaperFoldingDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.spatial,
    secondary: {SkillAxis.logic},
    generatorVersion: PaperFoldingDeck.generatorVersion,
    scoreVersion: PaperFoldingRun.scoreVersion,
    cues: {GameCue.shape, GameCue.position},
    dailyTraining: false,
  ),
  tangram(
    TangramDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.spatial,
    secondary: {SkillAxis.logic},
    generatorVersion: TangramDeck.generatorVersion,
    scoreVersion: TangramRun.scoreVersion,
    cues: {GameCue.shape, GameCue.position},
    dailyTraining: false,
  ),
  shapeAssembly(
    ShapeAssemblyDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.spatial,
    secondary: {SkillAxis.logic},
    generatorVersion: ShapeAssemblyDeck.generatorVersion,
    scoreVersion: ShapeAssemblyRun.scoreVersion,
    cues: {GameCue.shape, GameCue.position},
    dailyTraining: false,
  ),
  perspectiveMatch(
    PerspectiveMatchDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.spatial,
    secondary: {SkillAxis.logic},
    generatorVersion: PerspectiveMatchDeck.generatorVersion,
    scoreVersion: PerspectiveMatchRun.scoreVersion,
    cues: {GameCue.shape, GameCue.position},
    dailyTraining: false,
  ),
  threeDRotation(
    ThreeDRotationDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.spatial,
    secondary: {SkillAxis.logic},
    generatorVersion: ThreeDRotationDeck.generatorVersion,
    scoreVersion: ThreeDRotationRun.scoreVersion,
    cues: {GameCue.shape, GameCue.position},
    dailyTraining: false,
  ),
  shadowMatch(
    ShadowMatchDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.spatial,
    secondary: {SkillAxis.logic},
    generatorVersion: ShadowMatchDeck.generatorVersion,
    scoreVersion: ShadowMatchRun.scoreVersion,
    cues: {GameCue.shape, GameCue.position},
    dailyTraining: false,
  ),
  blockConstruction(
    BlockConstructionDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.spatial,
    secondary: {SkillAxis.problemSolving},
    generatorVersion: BlockConstructionDeck.generatorVersion,
    scoreVersion: BlockConstructionRun.scoreVersion,
    cues: {GameCue.shape, GameCue.position},
    dailyTraining: false,
  ),
  mazeNavigation(
    MazeNavigationDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.spatial,
    secondary: {SkillAxis.problemSolving},
    generatorVersion: MazeNavigationDeck.generatorVersion,
    scoreVersion: MazeNavigationRun.scoreVersion,
    cues: {GameCue.position},
    dailyTraining: false,
  ),
  objectOrientation(
    ObjectOrientationDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.spatial,
    secondary: {SkillAxis.logic},
    generatorVersion: ObjectOrientationDeck.generatorVersion,
    scoreVersion: ObjectOrientationRun.scoreVersion,
    cues: {GameCue.shape, GameCue.position},
    dailyTraining: false,
  ),
  spatialGrid(
    SpatialGridDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.spatial,
    secondary: {SkillAxis.logic},
    generatorVersion: SpatialGridDeck.generatorVersion,
    scoreVersion: SpatialGridRun.scoreVersion,
    cues: {GameCue.shape, GameCue.position, GameCue.word},
    dailyTraining: false,
  ),
  shapeTransformation(
    ShapeTransformationDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.spatial,
    secondary: {SkillAxis.patterns},
    generatorVersion: ShapeTransformationDeck.generatorVersion,
    scoreVersion: ShapeTransformationRun.scoreVersion,
    cues: {GameCue.shape},
    dailyTraining: false,
  ),
  isometricBuilder(
    IsometricBuilderDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.spatial,
    secondary: {SkillAxis.logic},
    generatorVersion: IsometricBuilderDeck.generatorVersion,
    scoreVersion: IsometricBuilderRun.scoreVersion,
    cues: {GameCue.shape, GameCue.position},
    dailyTraining: false,
  ),
  colorRush(
    ColorRushDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.speed,
    secondary: {SkillAxis.attention},
    generatorVersion: ColorRushDeck.generatorVersion,
    scoreVersion: ColorRushRun.scoreVersion,
    cues: {GameCue.color, GameCue.shape},
    dailyTraining: false,
    timedScored: true,
  ),
  rapidSorting(
    RapidSortingDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.speed,
    secondary: {SkillAxis.logic},
    generatorVersion: RapidSortingDeck.generatorVersion,
    scoreVersion: RapidSortingRun.scoreVersion,
    cues: {GameCue.number, GameCue.word},
    dailyTraining: false,
    timedScored: true,
  ),
  symbolSprint(
    SymbolSprintDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.speed,
    secondary: {SkillAxis.attention},
    generatorVersion: SymbolSprintDeck.generatorVersion,
    scoreVersion: SymbolSprintRun.scoreVersion,
    cues: {GameCue.shape},
    dailyTraining: false,
    timedScored: true,
  ),
  flashCompare(
    FlashCompareDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.speed,
    secondary: {SkillAxis.attention},
    generatorVersion: FlashCompareDeck.generatorVersion,
    scoreVersion: FlashCompareRun.scoreVersion,
    cues: {GameCue.shape, GameCue.color, GameCue.number},
    dailyTraining: false,
    timedScored: true,
  ),
  speedDecision(
    SpeedDecisionDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.speed,
    secondary: {SkillAxis.logic},
    generatorVersion: SpeedDecisionDeck.generatorVersion,
    scoreVersion: SpeedDecisionRun.scoreVersion,
    cues: {GameCue.number, GameCue.word},
    dailyTraining: false,
    timedScored: true,
  ),
  numberRush(
    NumberRushDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.speed,
    secondary: {SkillAxis.math},
    generatorVersion: NumberRushDeck.generatorVersion,
    scoreVersion: NumberRushRun.scoreVersion,
    cues: {GameCue.number},
    dailyTraining: false,
    timedScored: true,
  ),
  directionRush(
    DirectionRushDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.speed,
    secondary: {SkillAxis.attention},
    generatorVersion: DirectionRushDeck.generatorVersion,
    scoreVersion: DirectionRushRun.scoreVersion,
    cues: {GameCue.shape, GameCue.position},
    dailyTraining: false,
    timedScored: true,
  ),
  reflexSwitch(
    ReflexSwitchDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.speed,
    secondary: {SkillAxis.multitasking},
    generatorVersion: ReflexSwitchDeck.generatorVersion,
    scoreVersion: ReflexSwitchRun.scoreVersion,
    cues: {GameCue.number, GameCue.word, GameCue.shape},
    dailyTraining: false,
    timedScored: true,
  ),
  colorPattern(
    ColorPatternDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.patterns,
    secondary: {SkillAxis.logic},
    generatorVersion: ColorPatternDeck.generatorVersion,
    scoreVersion: ColorPatternRun.scoreVersion,
    cues: {GameCue.color, GameCue.shape},
    dailyTraining: false,
  ),
  rhythmPattern(
    RhythmPatternDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.patterns,
    secondary: {SkillAxis.memory},
    generatorVersion: RhythmPatternDeck.generatorVersion,
    scoreVersion: RhythmPatternRun.scoreVersion,
    cues: {GameCue.position},
    dailyTraining: false,
  ),
  symmetry(
    SymmetryDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.patterns,
    secondary: {SkillAxis.spatial},
    generatorVersion: SymmetryDeck.generatorVersion,
    scoreVersion: SymmetryRun.scoreVersion,
    cues: {GameCue.position, GameCue.shape},
    dailyTraining: false,
  ),
  patternCompletion(
    PatternCompletionDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.patterns,
    secondary: {SkillAxis.spatial},
    generatorVersion: PatternCompletionDeck.generatorVersion,
    scoreVersion: PatternCompletionRun.scoreVersion,
    cues: {GameCue.color, GameCue.shape, GameCue.position},
    dailyTraining: false,
  ),
  mosaicMatch(
    MosaicMatchDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.patterns,
    secondary: {SkillAxis.spatial},
    generatorVersion: MosaicMatchDeck.generatorVersion,
    scoreVersion: MosaicMatchRun.scoreVersion,
    cues: {GameCue.shape, GameCue.position},
    dailyTraining: false,
  ),
  fractalPattern(
    FractalPatternDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.patterns,
    secondary: {SkillAxis.logic},
    generatorVersion: FractalPatternDeck.generatorVersion,
    scoreVersion: FractalPatternRun.scoreVersion,
    cues: {GameCue.shape, GameCue.position},
    dailyTraining: false,
  ),
  tilePattern(
    TilePatternDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.patterns,
    secondary: {SkillAxis.spatial},
    generatorVersion: TilePatternDeck.generatorVersion,
    scoreVersion: TilePatternRun.scoreVersion,
    cues: {GameCue.color, GameCue.shape, GameCue.position},
    dailyTraining: false,
  ),
  visualAnalogy(
    VisualAnalogyDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.patterns,
    secondary: {SkillAxis.logic},
    generatorVersion: VisualAnalogyDeck.generatorVersion,
    scoreVersion: VisualAnalogyRun.scoreVersion,
    cues: {GameCue.shape, GameCue.color},
    dailyTraining: false,
  ),
  gridTransformation(
    GridTransformationDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.patterns,
    secondary: {SkillAxis.logic},
    generatorVersion: GridTransformationDeck.generatorVersion,
    scoreVersion: GridTransformationRun.scoreVersion,
    cues: {GameCue.color, GameCue.shape, GameCue.position},
    dailyTraining: false,
  ),
  hiddenRule(
    HiddenRuleDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.patterns,
    secondary: {SkillAxis.logic},
    generatorVersion: HiddenRuleDeck.generatorVersion,
    scoreVersion: HiddenRuleRun.scoreVersion,
    cues: {GameCue.shape, GameCue.color, GameCue.number},
    dailyTraining: false,
  ),
  patternSorting(
    PatternSortingDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.patterns,
    secondary: {SkillAxis.attention},
    generatorVersion: PatternSortingDeck.generatorVersion,
    scoreVersion: PatternSortingRun.scoreVersion,
    cues: {GameCue.shape, GameCue.color, GameCue.number},
    dailyTraining: false,
  ),
  sequenceEvolution(
    SequenceEvolutionDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.patterns,
    secondary: {SkillAxis.memory},
    generatorVersion: SequenceEvolutionDeck.generatorVersion,
    scoreVersion: SequenceEvolutionRun.scoreVersion,
    cues: {GameCue.shape, GameCue.color, GameCue.position},
    dailyTraining: false,
  ),
  multiAttribute(
    MultiAttributeDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.patterns,
    secondary: {SkillAxis.logic},
    generatorVersion: MultiAttributeDeck.generatorVersion,
    scoreVersion: MultiAttributeRun.scoreVersion,
    cues: {GameCue.shape, GameCue.color, GameCue.number},
    dailyTraining: false,
  ),
  pipeConnect(
    PipeConnectDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.problemSolving,
    secondary: {SkillAxis.spatial},
    generatorVersion: PipeConnectDeck.generatorVersion,
    scoreVersion: PipeConnectRun.scoreVersion,
    cues: {GameCue.shape, GameCue.position},
    dailyTraining: false,
  ),
  flowNetwork(
    FlowNetworkDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.problemSolving,
    secondary: {SkillAxis.spatial},
    generatorVersion: FlowNetworkDeck.generatorVersion,
    scoreVersion: FlowNetworkRun.scoreVersion,
    cues: {GameCue.color, GameCue.shape, GameCue.position},
    dailyTraining: false,
  ),
  sokoban(
    SokobanDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.problemSolving,
    secondary: {SkillAxis.spatial},
    generatorVersion: SokobanDeck.generatorVersion,
    scoreVersion: SokobanRun.scoreVersion,
    cues: {GameCue.position},
    dailyTraining: false,
  ),
  unblock(
    UnblockDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.problemSolving,
    secondary: {SkillAxis.spatial},
    generatorVersion: UnblockDeck.generatorVersion,
    scoreVersion: UnblockRun.scoreVersion,
    cues: {GameCue.position, GameCue.number},
    dailyTraining: false,
  ),
  resourcePlanner(
    ResourcePlannerDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.problemSolving,
    secondary: {SkillAxis.logic},
    generatorVersion: ResourcePlannerDeck.generatorVersion,
    scoreVersion: ResourcePlannerRun.scoreVersion,
    cues: {GameCue.color, GameCue.shape, GameCue.number},
    dailyTraining: false,
  ),
  routeOptimizer(
    RouteOptimizerDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.problemSolving,
    secondary: {SkillAxis.math},
    generatorVersion: RouteOptimizerDeck.generatorVersion,
    scoreVersion: RouteOptimizerRun.scoreVersion,
    cues: {GameCue.number, GameCue.position},
    dailyTraining: false,
  ),
  bridgeBuilder(
    BridgeBuilderDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.problemSolving,
    secondary: {SkillAxis.logic},
    generatorVersion: BridgeBuilderDeck.generatorVersion,
    scoreVersion: BridgeBuilderRun.scoreVersion,
    cues: {GameCue.number, GameCue.position},
    dailyTraining: false,
  ),
  circuitPuzzle(
    CircuitPuzzleDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.problemSolving,
    secondary: {SkillAxis.logic},
    generatorVersion: CircuitPuzzleDeck.generatorVersion,
    scoreVersion: CircuitPuzzleRun.scoreVersion,
    cues: {GameCue.word},
    dailyTraining: false,
  ),
  slidingPuzzle(
    SlidingPuzzleDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.problemSolving,
    secondary: {SkillAxis.spatial},
    generatorVersion: SlidingPuzzleDeck.generatorVersion,
    scoreVersion: SlidingPuzzleRun.scoreVersion,
    cues: {GameCue.number, GameCue.position},
    dailyTraining: false,
  ),
  trafficControl(
    TrafficControlDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.problemSolving,
    secondary: {SkillAxis.multitasking},
    generatorVersion: TrafficControlDeck.generatorVersion,
    scoreVersion: TrafficControlRun.scoreVersion,
    cues: {GameCue.position, GameCue.number},
    dailyTraining: false,
  ),
  gearPuzzle(
    GearPuzzleDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.problemSolving,
    secondary: {SkillAxis.math},
    generatorVersion: GearPuzzleDeck.generatorVersion,
    scoreVersion: GearPuzzleRun.scoreVersion,
    cues: {GameCue.number},
    dailyTraining: false,
  ),
  chainReaction(
    ChainReactionDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.problemSolving,
    secondary: {SkillAxis.spatial},
    generatorVersion: ChainReactionDeck.generatorVersion,
    scoreVersion: ChainReactionRun.scoreVersion,
    cues: {GameCue.position, GameCue.shape},
    dailyTraining: false,
  ),
  limitedMoves(
    LimitedMovesDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.problemSolving,
    secondary: {SkillAxis.logic},
    generatorVersion: LimitedMovesDeck.generatorVersion,
    scoreVersion: LimitedMovesRun.scoreVersion,
    cues: {GameCue.position},
    dailyTraining: false,
  ),
  splitAttention(
    SplitAttentionDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.multitasking,
    secondary: {SkillAxis.attention},
    generatorVersion: SplitAttentionDeck.generatorVersion,
    scoreVersion: SplitAttentionRun.scoreVersion,
    cues: {GameCue.color, GameCue.shape, GameCue.position},
    dailyTraining: false,
    timedScored: true,
  ),
  airTraffic(
    AirTrafficDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.multitasking,
    secondary: {SkillAxis.spatial},
    generatorVersion: AirTrafficDeck.generatorVersion,
    scoreVersion: AirTrafficRun.scoreVersion,
    cues: {GameCue.position},
    dailyTraining: false,
  ),
  trainDispatcher(
    TrainDispatcherDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.multitasking,
    secondary: {SkillAxis.problemSolving},
    generatorVersion: TrainDispatcherDeck.generatorVersion,
    scoreVersion: TrainDispatcherRun.scoreVersion,
    cues: {GameCue.color, GameCue.shape, GameCue.position},
    dailyTraining: false,
  ),
  kitchenManager(
    KitchenManagerDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.multitasking,
    secondary: {SkillAxis.math},
    generatorVersion: KitchenManagerDeck.generatorVersion,
    scoreVersion: KitchenManagerRun.scoreVersion,
    cues: {GameCue.number},
    dailyTraining: false,
  ),
  dualArithmetic(
    DualArithmeticDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.multitasking,
    secondary: {SkillAxis.math},
    generatorVersion: DualArithmeticDeck.generatorVersion,
    scoreVersion: DualArithmeticRun.scoreVersion,
    cues: {GameCue.number, GameCue.shape},
    dailyTraining: false,
    timedScored: true,
  ),
  signalManager(
    SignalManagerDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.multitasking,
    secondary: {SkillAxis.attention},
    generatorVersion: SignalManagerDeck.generatorVersion,
    scoreVersion: SignalManagerRun.scoreVersion,
    cues: {GameCue.color, GameCue.shape},
    dailyTraining: false,
    timedScored: true,
  ),
  memoryReaction(
    MemoryReactionDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.multitasking,
    secondary: {SkillAxis.memory},
    generatorVersion: MemoryReactionDeck.generatorVersion,
    scoreVersion: MemoryReactionRun.scoreVersion,
    cues: {GameCue.color, GameCue.shape, GameCue.position},
    dailyTraining: false,
    timedScored: true,
  ),
  controlCenter(
    ControlCenterDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.multitasking,
    secondary: {SkillAxis.problemSolving},
    generatorVersion: ControlCenterDeck.generatorVersion,
    scoreVersion: ControlCenterRun.scoreVersion,
    cues: {GameCue.number},
    dailyTraining: false,
  ),
  synonymMatch(
    SynonymMatchDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.language,
    secondary: {SkillAxis.memory},
    generatorVersion: SynonymMatchDeck.generatorVersion,
    scoreVersion: SynonymMatchRun.scoreVersion,
    cues: {GameCue.word},
    dailyTraining: false,
    authoredContent: true,
  ),
  antonymMatch(
    AntonymMatchDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.language,
    secondary: {SkillAxis.logic},
    generatorVersion: AntonymMatchDeck.generatorVersion,
    scoreVersion: AntonymMatchRun.scoreVersion,
    cues: {GameCue.word},
    dailyTraining: false,
    authoredContent: true,
  ),
  wordAssociation(
    WordAssociationDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.language,
    secondary: {SkillAxis.logic},
    generatorVersion: WordAssociationDeck.generatorVersion,
    scoreVersion: WordAssociationRun.scoreVersion,
    cues: {GameCue.word},
    dailyTraining: false,
    authoredContent: true,
  ),
  sentenceOrder(
    SentenceOrderDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.language,
    secondary: {SkillAxis.logic},
    generatorVersion: SentenceOrderDeck.generatorVersion,
    scoreVersion: SentenceOrderRun.scoreVersion,
    cues: {GameCue.word, GameCue.position},
    dailyTraining: false,
    authoredContent: true,
  ),
  missingWord(
    MissingWordDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.language,
    secondary: {SkillAxis.logic},
    generatorVersion: MissingWordDeck.generatorVersion,
    scoreVersion: MissingWordRun.scoreVersion,
    cues: {GameCue.word},
    dailyTraining: false,
    authoredContent: true,
  ),
  readingSprint(
    ReadingSprintDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.language,
    secondary: {SkillAxis.speed},
    generatorVersion: ReadingSprintDeck.generatorVersion,
    scoreVersion: ReadingSprintRun.scoreVersion,
    cues: {GameCue.word},
    dailyTraining: false,
    authoredContent: true,
  ),
  readingComprehension(
    ReadingComprehensionDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.language,
    secondary: {SkillAxis.logic},
    generatorVersion: ReadingComprehensionDeck.generatorVersion,
    scoreVersion: ReadingComprehensionRun.scoreVersion,
    cues: {GameCue.word},
    dailyTraining: false,
    authoredContent: true,
  ),
  vocabularyRecall(
    VocabularyRecallDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.language,
    secondary: {SkillAxis.memory},
    generatorVersion: VocabularyRecallDeck.generatorVersion,
    scoreVersion: VocabularyRecallRun.scoreVersion,
    cues: {GameCue.word},
    dailyTraining: false,
    authoredContent: true,
  ),
  spellingChallenge(
    SpellingChallengeDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.language,
    secondary: {SkillAxis.attention},
    generatorVersion: SpellingChallengeDeck.generatorVersion,
    scoreVersion: SpellingChallengeRun.scoreVersion,
    cues: {GameCue.word},
    dailyTraining: false,
    authoredContent: true,
  ),
  grammarFix(
    GrammarFixDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.language,
    secondary: {SkillAxis.logic},
    generatorVersion: GrammarFixDeck.generatorVersion,
    scoreVersion: GrammarFixRun.scoreVersion,
    cues: {GameCue.word},
    dailyTraining: false,
    authoredContent: true,
  ),
  wordCategories(
    WordCategoriesDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.language,
    secondary: {SkillAxis.logic},
    generatorVersion: WordCategoriesDeck.generatorVersion,
    scoreVersion: WordCategoriesRun.scoreVersion,
    cues: {GameCue.word},
    dailyTraining: false,
    authoredContent: true,
  ),
  verbalAnalogy(
    VerbalAnalogyDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.language,
    secondary: {SkillAxis.logic},
    generatorVersion: VerbalAnalogyDeck.generatorVersion,
    scoreVersion: VerbalAnalogyRun.scoreVersion,
    cues: {GameCue.word},
    dailyTraining: false,
    authoredContent: true,
  ),
  contextClues(
    ContextCluesDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.language,
    secondary: {SkillAxis.logic},
    generatorVersion: ContextCluesDeck.generatorVersion,
    scoreVersion: ContextCluesRun.scoreVersion,
    cues: {GameCue.word},
    dailyTraining: false,
    authoredContent: true,
  ),
  wordGrid(
    WordGridDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.language,
    secondary: {SkillAxis.attention},
    generatorVersion: WordGridDeck.generatorVersion,
    scoreVersion: WordGridRun.scoreVersion,
    cues: {GameCue.word},
    dailyTraining: false,
  ),
  wordGuess(
    WordGuessDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.language,
    secondary: {SkillAxis.logic},
    generatorVersion: WordGuessDeck.generatorVersion,
    scoreVersion: WordGuessRun.scoreVersion,
    cues: {GameCue.word},
    dailyTraining: false,
  ),
  fourGroups(
    FourGroupsDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.language,
    secondary: {SkillAxis.logic},
    generatorVersion: FourGroupsDeck.generatorVersion,
    scoreVersion: FourGroupsRun.scoreVersion,
    cues: {GameCue.word},
    dailyTraining: false,
    authoredContent: true,
  ),
  brevity(
    BrevityDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.language,
    secondary: {SkillAxis.attention},
    generatorVersion: BrevityDeck.generatorVersion,
    scoreVersion: BrevityRun.scoreVersion,
    cues: {GameCue.word},
    dailyTraining: false,
    authoredContent: true,
  ),
  wordLadder(
    WordLadderDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.language,
    secondary: {SkillAxis.problemSolving},
    generatorVersion: WordLadderDeck.generatorVersion,
    scoreVersion: WordLadderRun.scoreVersion,
    cues: {GameCue.word},
    dailyTraining: false,
  ),
  letterHive(
    LetterHiveDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.language,
    secondary: {SkillAxis.attention},
    generatorVersion: LetterHiveDeck.generatorVersion,
    scoreVersion: LetterHiveRun.scoreVersion,
    cues: {GameCue.word},
    dailyTraining: false,
  ),
  miniCrossword(
    MiniCrosswordDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.language,
    secondary: {SkillAxis.memory},
    generatorVersion: MiniCrosswordDeck.generatorVersion,
    scoreVersion: MiniCrosswordRun.scoreVersion,
    cues: {GameCue.word},
    dailyTraining: false,
    authoredContent: true,
  ),
  themeSearch(
    ThemeSearchDeck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.language,
    secondary: {SkillAxis.attention},
    generatorVersion: ThemeSearchDeck.generatorVersion,
    scoreVersion: ThemeSearchRun.scoreVersion,
    cues: {GameCue.word},
    dailyTraining: false,
    authoredContent: true,
  );

  const GameDefinition(
    this.id, {
    required this.primary,
    required this.generatorVersion,
    required this.scoreVersion,
    required this.cues,
    required this.access,
    this.secondary = const {},
    this.inputs = _buttonInput,
    this.untimedScored = true,
    this.timedScored = false,
    this.authoredContent = false,
    this.dailyTraining = true,
  });

  final String id;
  final SkillAxis primary;
  final Set<SkillAxis> secondary;
  final int generatorVersion;
  final int scoreVersion;
  final GameAccess access;
  final Set<GameInput> inputs;
  final Set<GameCue> cues;
  final bool untimedScored;

  /// Offers a timed scored pace with response deadlines.
  final bool timedScored;

  /// Draws from finite authored content rather than unbounded generation.
  final bool authoredContent;
  final bool dailyTraining;

  /// The mode compatibility matrix. Zen needs a self-paced scored pace and
  /// Time Attack a timed one, so their scores are never compared directly.
  /// Endless needs unbounded generation, Assessment a validated measure,
  /// and the plan-based modes, challenges, Marathon, Personal Best,
  /// Campaign and Local Duel replay any seeded deck.
  bool compatibleWith(GameMode mode) => switch (mode) {
    GameMode.dailyTraining =>
      dailyTraining && access == GameAccess.free && untimedScored,
    GameMode.zen => untimedScored,
    GameMode.timeAttack => timedScored,
    GameMode.endless => !authoredContent,
    GameMode.assessment => this == GameDefinition.addition,
    _ => true,
  };

  /// Whether the app can run this game in [mode] today.
  bool supports(GameMode mode) => mode.available && compatibleWith(mode);

  static final Map<String, GameDefinition> byId = Map.unmodifiable({
    for (final game in values) game.id: game,
  });
}
