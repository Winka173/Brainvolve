import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

import '../../features/garden/garden_backup.dart';
import '../../games/attention/color_conflict_rules.dart';
import '../../games/attention/color_conflict_session.dart';
import '../../games/attention/focus_target_rules.dart';
import '../../games/attention/focus_target_session.dart';
import '../../games/attention/visual_search_rules.dart';
import '../../games/attention/visual_search_session.dart';
import '../../games/framework/reference_session.dart';
import '../../games/language/anagram_rules.dart';
import '../../games/language/anagram_session.dart';
import '../../games/language/word_builder_rules.dart';
import '../../games/language/word_builder_session.dart';
import '../../games/logic/logic_grid_rules.dart';
import '../../games/logic/logic_session.dart';
import '../../games/logic/mini_sudoku_rules.dart';
import '../../games/logic/mini_sudoku_session.dart';
import '../../games/logic/number_sequence_rules.dart';
import '../../games/logic/number_sequence_session.dart';
import '../../games/logic/odd_one_out_rules.dart';
import '../../games/logic/odd_one_out_session.dart';
import '../../games/math/multiplication_rush_rules.dart';
import '../../games/math/multiplication_rush_session.dart';
import '../../games/math/quick_addition_rules.dart';
import '../../games/math/quick_addition_session.dart';
import '../../games/math/quick_subtraction_rules.dart';
import '../../games/math/quick_subtraction_session.dart';
import '../../games/memory/card_match_rules.dart';
import '../../games/memory/color_recall_rules.dart';
import '../../games/memory/color_recall_session.dart';
import '../../games/memory/face_name_rules.dart';
import '../../games/memory/face_name_session.dart';
import '../../games/memory/flash_memory_rules.dart';
import '../../games/memory/flash_memory_session.dart';
import '../../games/memory/hidden_objects_rules.dart';
import '../../games/memory/hidden_objects_session.dart';
import '../../games/memory/memory_path_rules.dart';
import '../../games/memory/memory_path_session.dart';
import '../../games/memory/number_recall_rules.dart';
import '../../games/memory/number_recall_session.dart';
import '../../games/memory/object_recall_rules.dart';
import '../../games/memory/object_recall_session.dart';
import '../../games/memory/reverse_sequence_rules.dart';
import '../../games/memory/reverse_sequence_session.dart';
import '../../games/memory/card_match_session.dart';
import '../../games/memory/memory_grid_rules.dart';
import '../../games/memory/memory_session_store.dart';
import '../../games/memory/sequence_recall_rules.dart';
import '../../games/memory/sequence_recall_session.dart';
import '../../games/memory/sound_memory_rules.dart';
import '../../games/memory/sound_memory_session.dart';
import '../../games/memory/story_recall_rules.dart';
import '../../games/memory/story_recall_session.dart';
import '../../games/memory/word_recall_rules.dart';
import '../../games/memory/word_recall_session.dart';
import '../../games/memory/dual_memory_rules.dart';
import '../../games/memory/dual_memory_session.dart';
import '../../games/memory/visual_snapshot_rules.dart';
import '../../games/memory/visual_snapshot_session.dart';
import '../../games/memory/location_recall_rules.dart';
import '../../games/memory/location_recall_session.dart';
import '../../games/memory/memory_matrix_rules.dart';
import '../../games/memory/memory_matrix_session.dart';
import '../../games/memory/n_back_rules.dart';
import '../../games/memory/n_back_session.dart';
import '../../games/logic/symbol_sequence_rules.dart';
import '../../games/logic/symbol_sequence_session.dart';
import '../../games/logic/truth_lies_rules.dart';
import '../../games/logic/truth_lies_session.dart';
import '../../games/logic/constraint_puzzle_rules.dart';
import '../../games/logic/constraint_puzzle_session.dart';
import '../../games/logic/code_breaker_rules.dart';
import '../../games/logic/code_breaker_session.dart';
import '../../games/logic/balance_logic_rules.dart';
import '../../games/logic/balance_logic_session.dart';
import '../../games/logic/order_puzzle_rules.dart';
import '../../games/logic/order_puzzle_session.dart';
import '../../games/logic/deduction_cards_rules.dart';
import '../../games/logic/deduction_cards_session.dart';
import '../../games/logic/boolean_challenge_rules.dart';
import '../../games/logic/boolean_challenge_session.dart';
import '../../games/logic/logic_gates_rules.dart';
import '../../games/logic/logic_gates_session.dart';
import '../../games/logic/set_theory_rules.dart';
import '../../games/logic/set_theory_session.dart';
import '../../games/logic/shape_deduction_rules.dart';
import '../../games/logic/shape_deduction_session.dart';
import '../../games/logic/river_crossing_rules.dart';
import '../../games/logic/river_crossing_session.dart';
import '../../games/logic/knights_tour_rules.dart';
import '../../games/logic/knights_tour_session.dart';
import '../../games/logic/domino_logic_rules.dart';
import '../../games/logic/domino_logic_session.dart';
import '../../games/logic/rule_discovery_rules.dart';
import '../../games/logic/rule_discovery_session.dart';
import '../../games/logic/detective_logic_rules.dart';
import '../../games/logic/detective_logic_session.dart';
import '../../games/attention/moving_target_rules.dart';
import '../../games/attention/moving_target_session.dart';
import '../../games/attention/difference_hunt_rules.dart';
import '../../games/attention/difference_hunt_session.dart';
import '../../games/attention/symbol_scanner_rules.dart';
import '../../games/attention/symbol_scanner_session.dart';
import '../../games/attention/focus_shift_rules.dart';
import '../../games/attention/focus_shift_session.dart';
import '../../games/attention/target_counting_rules.dart';
import '../../games/attention/target_counting_session.dart';
import '../../games/attention/ignore_noise_rules.dart';
import '../../games/attention/ignore_noise_session.dart';
import '../../games/attention/selective_attention_rules.dart';
import '../../games/attention/selective_attention_session.dart';
import '../../games/attention/signal_watch_rules.dart';
import '../../games/attention/signal_watch_session.dart';
import '../../games/attention/trail_connect_rules.dart';
import '../../games/attention/trail_connect_session.dart';
import '../../games/attention/peripheral_focus_rules.dart';
import '../../games/attention/peripheral_focus_session.dart';
import '../../games/attention/visual_filter_rules.dart';
import '../../games/attention/visual_filter_session.dart';
import '../../games/attention/attention_switch_rules.dart';
import '../../games/attention/attention_switch_session.dart';
import '../../games/math/division_master_rules.dart';
import '../../games/math/division_master_session.dart';
import '../../games/math/number_balance_rules.dart';
import '../../games/math/number_balance_session.dart';
import '../../games/math/equation_builder_rules.dart';
import '../../games/math/equation_builder_session.dart';
import '../../games/math/missing_number_rules.dart';
import '../../games/math/missing_number_session.dart';
import '../../games/math/math_sprint_rules.dart';
import '../../games/math/math_sprint_session.dart';
import '../../games/math/fraction_match_rules.dart';
import '../../games/math/fraction_match_session.dart';
import '../../games/math/percentage_challenge_rules.dart';
import '../../games/math/percentage_challenge_session.dart';
import '../../games/math/estimation_rules.dart';
import '../../games/math/estimation_session.dart';
import '../../games/math/number_tower_rules.dart';
import '../../games/math/number_tower_session.dart';
import '../../games/math/mental_arithmetic_rules.dart';
import '../../games/math/mental_arithmetic_session.dart';
import '../../games/math/number_sorting_rules.dart';
import '../../games/math/number_sorting_session.dart';
import '../../games/math/target_number_rules.dart';
import '../../games/math/target_number_session.dart';
import '../../games/math/prime_hunter_rules.dart';
import '../../games/math/prime_hunter_session.dart';
import '../../games/math/math_matrix_rules.dart';
import '../../games/math/math_matrix_session.dart';
import '../../games/math/ratio_puzzle_rules.dart';
import '../../games/math/ratio_puzzle_session.dart';
import '../../games/math/arithmetic_path_rules.dart';
import '../../games/math/arithmetic_path_session.dart';
import '../../games/math/financial_math_rules.dart';
import '../../games/math/financial_math_session.dart';
import '../../games/spatial/mirror_image_rules.dart';
import '../../games/spatial/mirror_image_session.dart';
import '../../games/spatial/paper_folding_rules.dart';
import '../../games/spatial/paper_folding_session.dart';
import '../../games/spatial/tangram_rules.dart';
import '../../games/spatial/tangram_session.dart';
import '../../games/spatial/shape_assembly_rules.dart';
import '../../games/spatial/shape_assembly_session.dart';
import '../../games/spatial/perspective_match_rules.dart';
import '../../games/spatial/perspective_match_session.dart';
import '../../games/spatial/three_d_rotation_rules.dart';
import '../../games/spatial/three_d_rotation_session.dart';
import '../../games/spatial/shadow_match_rules.dart';
import '../../games/spatial/shadow_match_session.dart';
import '../../games/spatial/block_construction_rules.dart';
import '../../games/spatial/maze_navigation_rules.dart';
import '../../games/spatial/object_orientation_rules.dart';
import '../../games/spatial/spatial_grid_rules.dart';
import '../../games/spatial/shape_transformation_rules.dart';
import '../../games/spatial/isometric_builder_rules.dart';
import '../../games/speed/color_rush_rules.dart';
import '../../games/speed/rapid_sorting_rules.dart';
import '../../games/speed/symbol_sprint_rules.dart';
import '../../games/speed/flash_compare_rules.dart';
import '../../games/speed/speed_decision_rules.dart';
import '../../games/speed/number_rush_rules.dart';
import '../../games/speed/direction_rush_rules.dart';
import '../../games/speed/reflex_switch_rules.dart';
import '../../games/patterns/color_pattern_rules.dart';
import '../../games/patterns/rhythm_pattern_rules.dart';
import '../../games/patterns/symmetry_rules.dart';
import '../../games/patterns/pattern_completion_rules.dart';
import '../../games/patterns/mosaic_match_rules.dart';
import '../../games/patterns/fractal_pattern_rules.dart';
import '../../games/patterns/tile_pattern_rules.dart';
import '../../games/patterns/visual_analogy_rules.dart';
import '../../games/patterns/grid_transformation_rules.dart';
import '../../games/patterns/hidden_rule_rules.dart';
import '../../games/patterns/pattern_sorting_rules.dart';
import '../../games/patterns/sequence_evolution_rules.dart';
import '../../games/patterns/multi_attribute_rules.dart';
import '../../games/problem_solving/pipe_connect_rules.dart';
import '../../games/problem_solving/flow_network_rules.dart';
import '../../games/problem_solving/sokoban_rules.dart';
import '../../games/problem_solving/unblock_rules.dart';
import '../../games/problem_solving/resource_planner_rules.dart';
import '../../games/problem_solving/route_optimizer_rules.dart';
import '../../games/problem_solving/bridge_builder_rules.dart';
import '../../games/problem_solving/circuit_puzzle_rules.dart';
import '../../games/problem_solving/sliding_puzzle_rules.dart';
import '../../games/problem_solving/traffic_control_rules.dart';
import '../../games/problem_solving/gear_puzzle_rules.dart';
import '../../games/problem_solving/chain_reaction_rules.dart';
import '../../games/problem_solving/limited_moves_rules.dart';
import '../../games/multitasking/split_attention_rules.dart';
import '../../games/multitasking/air_traffic_rules.dart';
import '../../games/multitasking/train_dispatcher_rules.dart';
import '../../games/multitasking/kitchen_manager_rules.dart';
import '../../games/multitasking/dual_arithmetic_rules.dart';
import '../../games/multitasking/signal_manager_rules.dart';
import '../../games/multitasking/memory_reaction_rules.dart';
import '../../games/multitasking/control_center_rules.dart';
import '../../games/language/synonym_match_rules.dart';
import '../../games/language/antonym_match_rules.dart';
import '../../games/language/word_association_rules.dart';
import '../../games/language/sentence_order_rules.dart';
import '../../games/language/missing_word_rules.dart';
import '../../games/language/reading_sprint_rules.dart';
import '../../games/language/reading_comprehension_rules.dart';
import '../../games/language/vocabulary_recall_rules.dart';
import '../../games/language/spelling_challenge_rules.dart';
import '../../games/language/grammar_fix_rules.dart';
import '../../games/language/word_categories_rules.dart';
import '../../games/language/verbal_analogy_rules.dart';
import '../../games/language/context_clues_rules.dart';
import '../../games/language/word_grid_rules.dart';
import '../../games/language/word_guess_rules.dart';
import '../../games/language/four_groups_rules.dart';
import '../../games/language/brevity_rules.dart';
import '../../games/language/word_ladder_rules.dart';
import '../../games/language/letter_hive_rules.dart';
import '../../games/language/mini_crossword_rules.dart';
import '../../games/language/theme_search_rules.dart';
import '../../games/logic/nonogram_rules.dart';
import '../../games/logic/logic_mines_rules.dart';
import '../../games/logic/takuzu_rules.dart';
import '../../games/logic/futoshiki_rules.dart';
import '../../games/logic/skyscrapers_rules.dart';
import '../../games/logic/akari_rules.dart';
import '../../games/logic/ken_ken_rules.dart';
import '../../games/logic/star_battle_rules.dart';
import '../../games/logic/mate_in_one_rules.dart';
import '../../games/problem_solving/lights_out_rules.dart';
import '../../games/math/tile_merge_rules.dart';
import '../../games/math/dot_estimate_rules.dart';
import '../../games/math/more_or_less_rules.dart';
import '../../games/math/make_target_rules.dart';
import '../../games/memory/pinball_recall_rules.dart';
import '../../games/attention/river_watch_rules.dart';
import '../../games/speed/spatial_match_rules.dart';
import '../../games/memory/no_repeat_rules.dart';
import '../../games/patterns/drum_beat_rules.dart';
import '../../games/spatial/tower_stack_rules.dart';
import '../../games/problem_solving/number_link_rules.dart';
import '../../games/problem_solving/flight_path_rules.dart';
import '../../games/spatial/block_construction_session.dart';
import '../../games/spatial/maze_navigation_session.dart';
import '../../games/spatial/object_orientation_session.dart';
import '../../games/spatial/spatial_grid_session.dart';
import '../../games/spatial/shape_transformation_session.dart';
import '../../games/spatial/isometric_builder_session.dart';
import '../../games/speed/color_rush_session.dart';
import '../../games/speed/rapid_sorting_session.dart';
import '../../games/speed/symbol_sprint_session.dart';
import '../../games/speed/flash_compare_session.dart';
import '../../games/speed/speed_decision_session.dart';
import '../../games/speed/number_rush_session.dart';
import '../../games/speed/direction_rush_session.dart';
import '../../games/speed/reflex_switch_session.dart';
import '../../games/patterns/color_pattern_session.dart';
import '../../games/patterns/rhythm_pattern_session.dart';
import '../../games/patterns/symmetry_session.dart';
import '../../games/patterns/pattern_completion_session.dart';
import '../../games/patterns/mosaic_match_session.dart';
import '../../games/patterns/fractal_pattern_session.dart';
import '../../games/patterns/tile_pattern_session.dart';
import '../../games/patterns/visual_analogy_session.dart';
import '../../games/patterns/grid_transformation_session.dart';
import '../../games/patterns/hidden_rule_session.dart';
import '../../games/patterns/pattern_sorting_session.dart';
import '../../games/patterns/sequence_evolution_session.dart';
import '../../games/patterns/multi_attribute_session.dart';
import '../../games/problem_solving/pipe_connect_session.dart';
import '../../games/problem_solving/flow_network_session.dart';
import '../../games/problem_solving/sokoban_session.dart';
import '../../games/problem_solving/unblock_session.dart';
import '../../games/problem_solving/resource_planner_session.dart';
import '../../games/problem_solving/route_optimizer_session.dart';
import '../../games/problem_solving/bridge_builder_session.dart';
import '../../games/problem_solving/circuit_puzzle_session.dart';
import '../../games/problem_solving/sliding_puzzle_session.dart';
import '../../games/problem_solving/traffic_control_session.dart';
import '../../games/problem_solving/gear_puzzle_session.dart';
import '../../games/problem_solving/chain_reaction_session.dart';
import '../../games/problem_solving/limited_moves_session.dart';
import '../../games/multitasking/split_attention_session.dart';
import '../../games/multitasking/air_traffic_session.dart';
import '../../games/multitasking/train_dispatcher_session.dart';
import '../../games/multitasking/kitchen_manager_session.dart';
import '../../games/multitasking/dual_arithmetic_session.dart';
import '../../games/multitasking/signal_manager_session.dart';
import '../../games/multitasking/memory_reaction_session.dart';
import '../../games/multitasking/control_center_session.dart';
import '../../games/language/synonym_match_session.dart';
import '../../games/language/antonym_match_session.dart';
import '../../games/language/word_association_session.dart';
import '../../games/language/sentence_order_session.dart';
import '../../games/language/missing_word_session.dart';
import '../../games/language/reading_sprint_session.dart';
import '../../games/language/reading_comprehension_session.dart';
import '../../games/language/vocabulary_recall_session.dart';
import '../../games/language/spelling_challenge_session.dart';
import '../../games/language/grammar_fix_session.dart';
import '../../games/language/word_categories_session.dart';
import '../../games/language/verbal_analogy_session.dart';
import '../../games/language/context_clues_session.dart';
import '../../games/language/word_grid_session.dart';
import '../../games/language/word_guess_session.dart';
import '../../games/language/four_groups_session.dart';
import '../../games/language/brevity_session.dart';
import '../../games/language/word_ladder_session.dart';
import '../../games/language/letter_hive_session.dart';
import '../../games/language/mini_crossword_session.dart';
import '../../games/language/theme_search_session.dart';
import '../../games/logic/nonogram_session.dart';
import '../../games/logic/logic_mines_session.dart';
import '../../games/logic/takuzu_session.dart';
import '../../games/logic/futoshiki_session.dart';
import '../../games/logic/skyscrapers_session.dart';
import '../../games/logic/akari_session.dart';
import '../../games/logic/ken_ken_session.dart';
import '../../games/logic/star_battle_session.dart';
import '../../games/logic/mate_in_one_session.dart';
import '../../games/problem_solving/lights_out_session.dart';
import '../../games/math/tile_merge_session.dart';
import '../../games/math/dot_estimate_session.dart';
import '../../games/math/more_or_less_session.dart';
import '../../games/math/make_target_session.dart';
import '../../games/memory/pinball_recall_session.dart';
import '../../games/attention/river_watch_session.dart';
import '../../games/speed/spatial_match_session.dart';
import '../../games/memory/no_repeat_session.dart';
import '../../games/patterns/drum_beat_session.dart';
import '../../games/spatial/tower_stack_session.dart';
import '../../games/problem_solving/number_link_session.dart';
import '../../games/problem_solving/flight_path_session.dart';
import '../../games/memory/symbol_recall_rules.dart';
import '../../games/memory/symbol_recall_session.dart';
import '../../games/multitasking/dual_task_rules.dart';
import '../../games/multitasking/dual_task_session.dart';
import '../../games/multitasking/task_switching_rules.dart';
import '../../games/multitasking/task_switching_session.dart';
import '../../games/patterns/pattern_matrix_rules.dart';
import '../../games/patterns/pattern_matrix_session.dart';
import '../../games/patterns/shape_sequence_rules.dart';
import '../../games/patterns/shape_sequence_session.dart';
import '../../games/problem_solving/tower_hanoi_rules.dart';
import '../../games/problem_solving/tower_hanoi_session.dart';
import '../../games/problem_solving/water_sort_rules.dart';
import '../../games/problem_solving/water_sort_session.dart';
import '../../games/spatial/cube_counting_rules.dart';
import '../../games/spatial/cube_counting_session.dart';
import '../../games/spatial/mental_rotation_rules.dart';
import '../../games/spatial/mental_rotation_session.dart';
import '../../games/speed/quick_match_rules.dart';
import '../../games/speed/quick_match_session.dart';
import '../../games/speed/reaction_tap_rules.dart';
import '../../games/speed/reaction_tap_session.dart';
import 'app_state_backup.dart';
import 'progression_backup.dart';

typedef ProgressEntry = ({MemorySession session, int? completedMs});

enum RestoreMode { merge, replace }

typedef RestoreReport = ({int added, int updated, bool keptLocalActive});

final class BackupTooLarge implements Exception {
  const BackupTooLarge();
}

final class BackupConflict implements Exception {
  const BackupConflict();
}

abstract interface class ProgressBackupStore {
  Future<ProgressBackup> exportProgress();
  Future<RestoreReport> restoreProgress(
    ProgressBackup backup,
    RestoreMode mode,
  );
  Future<void> resetLocalProgress();
}

final class ProgressBackup {
  ProgressBackup(
    Iterable<ProgressEntry> entries, {
    Iterable<LogicSession>? logicSessions,
    Iterable<ColorSession>? colorSessions,
    Iterable<AdditionSession>? additionSessions,
    Iterable<RotationSession>? rotationSessions,
    Iterable<ReactionSession>? reactionSessions,
    Iterable<WordSession>? wordSessions,
    Iterable<WaterSession>? waterSessions,
    Iterable<PatternSession>? patternSessions,
    Iterable<DualSession>? dualSessions,
    Iterable<SequenceSession>? sequenceSessions,
    Iterable<CardMatchSession>? cardMatchSessions,
    Iterable<NumberSequenceSession>? numberSequenceSessions,
    Iterable<OddOneOutSession>? oddOneOutSessions,
    Iterable<SudokuSession>? sudokuSessions,
    Iterable<FocusTargetSession>? focusTargetSessions,
    Iterable<VisualSearchSession>? visualSearchSessions,
    Iterable<SubtractionSession>? subtractionSessions,
    Iterable<MultiplicationSession>? multiplicationSessions,
    Iterable<CubeCountingSession>? cubeCountingSessions,
    Iterable<QuickMatchSession>? quickMatchSessions,
    Iterable<HanoiSession>? hanoiSessions,
    Iterable<ShapeSequenceSession>? shapeSequenceSessions,
    Iterable<TaskSwitchingSession>? taskSwitchingSessions,
    Iterable<AnagramSession>? anagramSessions,
    Iterable<ObjectRecallSession>? objectRecallSessions,
    Iterable<NumberRecallSession>? numberRecallSessions,
    Iterable<ColorRecallSession>? colorRecallSessions,
    Iterable<FaceNameSession>? faceNameSessions,
    Iterable<SoundMemorySession>? soundMemorySessions,
    Iterable<MemoryPathSession>? memoryPathSessions,
    Iterable<HiddenObjectsSession>? hiddenObjectsSessions,
    Iterable<FlashMemorySession>? flashMemorySessions,
    Iterable<ReverseSequenceSession>? reverseSequenceSessions,
    Iterable<SymbolRecallSession>? symbolRecallSessions,
    Iterable<StoryRecallSession>? storyRecallSessions,
    Iterable<WordRecallSession>? wordRecallSessions,
    Iterable<DualMemorySession>? dualMemorySessions,
    Iterable<VisualSnapshotSession>? visualSnapshotSessions,
    Iterable<LocationRecallSession>? locationRecallSessions,
    Iterable<MemoryMatrixSession>? memoryMatrixSessions,
    Iterable<NBackSession>? nBackSessions,
    Iterable<SymbolSequenceSession>? symbolSequenceSessions,
    Iterable<TruthLiesSession>? truthLiesSessions,
    Iterable<ConstraintPuzzleSession>? constraintPuzzleSessions,
    Iterable<CodeBreakerSession>? codeBreakerSessions,
    Iterable<BalanceLogicSession>? balanceLogicSessions,
    Iterable<OrderPuzzleSession>? orderPuzzleSessions,
    Iterable<DeductionCardsSession>? deductionCardsSessions,
    Iterable<BooleanChallengeSession>? booleanChallengeSessions,
    Iterable<LogicGatesSession>? logicGatesSessions,
    Iterable<SetTheorySession>? setTheorySessions,
    Iterable<ShapeDeductionSession>? shapeDeductionSessions,
    Iterable<RiverCrossingSession>? riverCrossingSessions,
    Iterable<KnightsTourSession>? knightsTourSessions,
    Iterable<DominoLogicSession>? dominoLogicSessions,
    Iterable<RuleDiscoverySession>? ruleDiscoverySessions,
    Iterable<DetectiveLogicSession>? detectiveLogicSessions,
    Iterable<MovingTargetSession>? movingTargetSessions,
    Iterable<DifferenceHuntSession>? differenceHuntSessions,
    Iterable<SymbolScannerSession>? symbolScannerSessions,
    Iterable<FocusShiftSession>? focusShiftSessions,
    Iterable<TargetCountingSession>? targetCountingSessions,
    Iterable<IgnoreNoiseSession>? ignoreNoiseSessions,
    Iterable<SelectiveAttentionSession>? selectiveAttentionSessions,
    Iterable<SignalWatchSession>? signalWatchSessions,
    Iterable<TrailConnectSession>? trailConnectSessions,
    Iterable<PeripheralFocusSession>? peripheralFocusSessions,
    Iterable<VisualFilterSession>? visualFilterSessions,
    Iterable<AttentionSwitchSession>? attentionSwitchSessions,
    Iterable<DivisionMasterSession>? divisionMasterSessions,
    Iterable<NumberBalanceSession>? numberBalanceSessions,
    Iterable<EquationBuilderSession>? equationBuilderSessions,
    Iterable<MissingNumberSession>? missingNumberSessions,
    Iterable<MathSprintSession>? mathSprintSessions,
    Iterable<FractionMatchSession>? fractionMatchSessions,
    Iterable<PercentageChallengeSession>? percentageChallengeSessions,
    Iterable<EstimationSession>? estimationSessions,
    Iterable<NumberTowerSession>? numberTowerSessions,
    Iterable<MentalArithmeticSession>? mentalArithmeticSessions,
    Iterable<NumberSortingSession>? numberSortingSessions,
    Iterable<TargetNumberSession>? targetNumberSessions,
    Iterable<PrimeHunterSession>? primeHunterSessions,
    Iterable<MathMatrixSession>? mathMatrixSessions,
    Iterable<RatioPuzzleSession>? ratioPuzzleSessions,
    Iterable<ArithmeticPathSession>? arithmeticPathSessions,
    Iterable<FinancialMathSession>? financialMathSessions,
    Iterable<MirrorImageSession>? mirrorImageSessions,
    Iterable<PaperFoldingSession>? paperFoldingSessions,
    Iterable<TangramSession>? tangramSessions,
    Iterable<ShapeAssemblySession>? shapeAssemblySessions,
    Iterable<PerspectiveMatchSession>? perspectiveMatchSessions,
    Iterable<ThreeDRotationSession>? threeDRotationSessions,
    Iterable<ShadowMatchSession>? shadowMatchSessions,
    Iterable<BlockConstructionSession>? blockConstructionSessions,
    Iterable<MazeNavigationSession>? mazeNavigationSessions,
    Iterable<ObjectOrientationSession>? objectOrientationSessions,
    Iterable<SpatialGridSession>? spatialGridSessions,
    Iterable<ShapeTransformationSession>? shapeTransformationSessions,
    Iterable<IsometricBuilderSession>? isometricBuilderSessions,
    Iterable<ColorRushSession>? colorRushSessions,
    Iterable<RapidSortingSession>? rapidSortingSessions,
    Iterable<SymbolSprintSession>? symbolSprintSessions,
    Iterable<FlashCompareSession>? flashCompareSessions,
    Iterable<SpeedDecisionSession>? speedDecisionSessions,
    Iterable<NumberRushSession>? numberRushSessions,
    Iterable<DirectionRushSession>? directionRushSessions,
    Iterable<ReflexSwitchSession>? reflexSwitchSessions,
    Iterable<ColorPatternSession>? colorPatternSessions,
    Iterable<RhythmPatternSession>? rhythmPatternSessions,
    Iterable<SymmetrySession>? symmetrySessions,
    Iterable<PatternCompletionSession>? patternCompletionSessions,
    Iterable<MosaicMatchSession>? mosaicMatchSessions,
    Iterable<FractalPatternSession>? fractalPatternSessions,
    Iterable<TilePatternSession>? tilePatternSessions,
    Iterable<VisualAnalogySession>? visualAnalogySessions,
    Iterable<GridTransformationSession>? gridTransformationSessions,
    Iterable<HiddenRuleSession>? hiddenRuleSessions,
    Iterable<PatternSortingSession>? patternSortingSessions,
    Iterable<SequenceEvolutionSession>? sequenceEvolutionSessions,
    Iterable<MultiAttributeSession>? multiAttributeSessions,
    Iterable<PipeConnectSession>? pipeConnectSessions,
    Iterable<FlowNetworkSession>? flowNetworkSessions,
    Iterable<SokobanSession>? sokobanSessions,
    Iterable<UnblockSession>? unblockSessions,
    Iterable<ResourcePlannerSession>? resourcePlannerSessions,
    Iterable<RouteOptimizerSession>? routeOptimizerSessions,
    Iterable<BridgeBuilderSession>? bridgeBuilderSessions,
    Iterable<CircuitPuzzleSession>? circuitPuzzleSessions,
    Iterable<SlidingPuzzleSession>? slidingPuzzleSessions,
    Iterable<TrafficControlSession>? trafficControlSessions,
    Iterable<GearPuzzleSession>? gearPuzzleSessions,
    Iterable<ChainReactionSession>? chainReactionSessions,
    Iterable<LimitedMovesSession>? limitedMovesSessions,
    Iterable<SplitAttentionSession>? splitAttentionSessions,
    Iterable<AirTrafficSession>? airTrafficSessions,
    Iterable<TrainDispatcherSession>? trainDispatcherSessions,
    Iterable<KitchenManagerSession>? kitchenManagerSessions,
    Iterable<DualArithmeticSession>? dualArithmeticSessions,
    Iterable<SignalManagerSession>? signalManagerSessions,
    Iterable<MemoryReactionSession>? memoryReactionSessions,
    Iterable<ControlCenterSession>? controlCenterSessions,
    Iterable<SynonymMatchSession>? synonymMatchSessions,
    Iterable<AntonymMatchSession>? antonymMatchSessions,
    Iterable<WordAssociationSession>? wordAssociationSessions,
    Iterable<SentenceOrderSession>? sentenceOrderSessions,
    Iterable<MissingWordSession>? missingWordSessions,
    Iterable<ReadingSprintSession>? readingSprintSessions,
    Iterable<ReadingComprehensionSession>? readingComprehensionSessions,
    Iterable<VocabularyRecallSession>? vocabularyRecallSessions,
    Iterable<SpellingChallengeSession>? spellingChallengeSessions,
    Iterable<GrammarFixSession>? grammarFixSessions,
    Iterable<WordCategoriesSession>? wordCategoriesSessions,
    Iterable<VerbalAnalogySession>? verbalAnalogySessions,
    Iterable<ContextCluesSession>? contextCluesSessions,
    Iterable<WordGridSession>? wordGridSessions,
    Iterable<WordGuessSession>? wordGuessSessions,
    Iterable<FourGroupsSession>? fourGroupsSessions,
    Iterable<BrevitySession>? brevitySessions,
    Iterable<WordLadderSession>? wordLadderSessions,
    Iterable<LetterHiveSession>? letterHiveSessions,
    Iterable<MiniCrosswordSession>? miniCrosswordSessions,
    Iterable<ThemeSearchSession>? themeSearchSessions,
    Iterable<NonogramSession>? nonogramSessions,
    Iterable<LogicMinesSession>? logicMinesSessions,
    Iterable<TakuzuSession>? takuzuSessions,
    Iterable<FutoshikiSession>? futoshikiSessions,
    Iterable<SkyscrapersSession>? skyscrapersSessions,
    Iterable<AkariSession>? akariSessions,
    Iterable<KenKenSession>? kenKenSessions,
    Iterable<StarBattleSession>? starBattleSessions,
    Iterable<MateInOneSession>? mateInOneSessions,
    Iterable<LightsOutSession>? lightsOutSessions,
    Iterable<TileMergeSession>? tileMergeSessions,
    Iterable<DotEstimateSession>? dotEstimateSessions,
    Iterable<MoreOrLessSession>? moreOrLessSessions,
    Iterable<MakeTargetSession>? makeTargetSessions,
    Iterable<PinballRecallSession>? pinballRecallSessions,
    Iterable<RiverWatchSession>? riverWatchSessions,
    Iterable<SpatialMatchSession>? spatialMatchSessions,
    Iterable<NoRepeatSession>? noRepeatSessions,
    Iterable<DrumBeatSession>? drumBeatSessions,
    Iterable<TowerStackSession>? towerStackSessions,
    Iterable<NumberLinkSession>? numberLinkSessions,
    Iterable<FlightPathSession>? flightPathSessions,
    GardenBackup? garden,
    ProgressionBackup? progression,
    Iterable<AdditionSession>? additionAssessments,
    AppStateBackup? appState,
  }) : this._(
         entries,
         logicSessions,
         colorSessions,
         additionSessions,
         rotationSessions,
         reactionSessions,
         wordSessions,
         waterSessions,
         patternSessions,
         dualSessions,
         sequenceSessions,
         cardMatchSessions,
         numberSequenceSessions,
         oddOneOutSessions,
         sudokuSessions,
         focusTargetSessions,
         visualSearchSessions,
         subtractionSessions,
         multiplicationSessions,
         cubeCountingSessions,
         quickMatchSessions,
         hanoiSessions,
         shapeSequenceSessions,
         taskSwitchingSessions,
         anagramSessions,
         objectRecallSessions,
         numberRecallSessions,
         colorRecallSessions,
         faceNameSessions,
         soundMemorySessions,
         memoryPathSessions,
         hiddenObjectsSessions,
         flashMemorySessions,
         reverseSequenceSessions,
         symbolRecallSessions,
         storyRecallSessions,
         wordRecallSessions,
         dualMemorySessions,
         visualSnapshotSessions,
         locationRecallSessions,
         memoryMatrixSessions,
         nBackSessions,
         symbolSequenceSessions,
         truthLiesSessions,
         constraintPuzzleSessions,
         codeBreakerSessions,
         balanceLogicSessions,
         orderPuzzleSessions,
         deductionCardsSessions,
         booleanChallengeSessions,
         logicGatesSessions,
         setTheorySessions,
         shapeDeductionSessions,
         riverCrossingSessions,
         knightsTourSessions,
         dominoLogicSessions,
         ruleDiscoverySessions,
         detectiveLogicSessions,
         movingTargetSessions,
         differenceHuntSessions,
         symbolScannerSessions,
         focusShiftSessions,
         targetCountingSessions,
         ignoreNoiseSessions,
         selectiveAttentionSessions,
         signalWatchSessions,
         trailConnectSessions,
         peripheralFocusSessions,
         visualFilterSessions,
         attentionSwitchSessions,
         divisionMasterSessions,
         numberBalanceSessions,
         equationBuilderSessions,
         missingNumberSessions,
         mathSprintSessions,
         fractionMatchSessions,
         percentageChallengeSessions,
         estimationSessions,
         numberTowerSessions,
         mentalArithmeticSessions,
         numberSortingSessions,
         targetNumberSessions,
         primeHunterSessions,
         mathMatrixSessions,
         ratioPuzzleSessions,
         arithmeticPathSessions,
         financialMathSessions,
         mirrorImageSessions,
         paperFoldingSessions,
         tangramSessions,
         shapeAssemblySessions,
         perspectiveMatchSessions,
         threeDRotationSessions,
         shadowMatchSessions,
         blockConstructionSessions,
         mazeNavigationSessions,
         objectOrientationSessions,
         spatialGridSessions,
         shapeTransformationSessions,
         isometricBuilderSessions,
         colorRushSessions,
         rapidSortingSessions,
         symbolSprintSessions,
         flashCompareSessions,
         speedDecisionSessions,
         numberRushSessions,
         directionRushSessions,
         reflexSwitchSessions,
         colorPatternSessions,
         rhythmPatternSessions,
         symmetrySessions,
         patternCompletionSessions,
         mosaicMatchSessions,
         fractalPatternSessions,
         tilePatternSessions,
         visualAnalogySessions,
         gridTransformationSessions,
         hiddenRuleSessions,
         patternSortingSessions,
         sequenceEvolutionSessions,
         multiAttributeSessions,
         pipeConnectSessions,
         flowNetworkSessions,
         sokobanSessions,
         unblockSessions,
         resourcePlannerSessions,
         routeOptimizerSessions,
         bridgeBuilderSessions,
         circuitPuzzleSessions,
         slidingPuzzleSessions,
         trafficControlSessions,
         gearPuzzleSessions,
         chainReactionSessions,
         limitedMovesSessions,
         splitAttentionSessions,
         airTrafficSessions,
         trainDispatcherSessions,
         kitchenManagerSessions,
         dualArithmeticSessions,
         signalManagerSessions,
         memoryReactionSessions,
         controlCenterSessions,
         synonymMatchSessions,
         antonymMatchSessions,
         wordAssociationSessions,
         sentenceOrderSessions,
         missingWordSessions,
         readingSprintSessions,
         readingComprehensionSessions,
         vocabularyRecallSessions,
         spellingChallengeSessions,
         grammarFixSessions,
         wordCategoriesSessions,
         verbalAnalogySessions,
         contextCluesSessions,
         wordGridSessions,
         wordGuessSessions,
         fourGroupsSessions,
         brevitySessions,
         wordLadderSessions,
         letterHiveSessions,
         miniCrosswordSessions,
         themeSearchSessions,
         nonogramSessions,
         logicMinesSessions,
         takuzuSessions,
         futoshikiSessions,
         skyscrapersSessions,
         akariSessions,
         kenKenSessions,
         starBattleSessions,
         mateInOneSessions,
         lightsOutSessions,
         tileMergeSessions,
         dotEstimateSessions,
         moreOrLessSessions,
         makeTargetSessions,
         pinballRecallSessions,
         riverWatchSessions,
         spatialMatchSessions,
         noRepeatSessions,
         drumBeatSessions,
         towerStackSessions,
         numberLinkSessions,
         flightPathSessions,
         garden: garden,
         progression: progression,
         additionAssessments: additionAssessments,
         appState: appState,
         scoped:
             additionSessions != null ||
             rotationSessions != null ||
             reactionSessions != null ||
             wordSessions != null ||
             waterSessions != null ||
             patternSessions != null ||
             dualSessions != null ||
             sequenceSessions != null ||
             cardMatchSessions != null ||
             numberSequenceSessions != null ||
             oddOneOutSessions != null ||
             sudokuSessions != null ||
             focusTargetSessions != null ||
             visualSearchSessions != null ||
             subtractionSessions != null ||
             multiplicationSessions != null ||
             cubeCountingSessions != null ||
             quickMatchSessions != null ||
             hanoiSessions != null ||
             shapeSequenceSessions != null ||
             taskSwitchingSessions != null ||
             anagramSessions != null ||
             objectRecallSessions != null ||
             numberRecallSessions != null ||
             colorRecallSessions != null ||
             faceNameSessions != null ||
             soundMemorySessions != null ||
             memoryPathSessions != null ||
             hiddenObjectsSessions != null ||
             flashMemorySessions != null ||
             reverseSequenceSessions != null ||
             symbolRecallSessions != null ||
             storyRecallSessions != null ||
             wordRecallSessions != null ||
             dualMemorySessions != null ||
             visualSnapshotSessions != null ||
             locationRecallSessions != null ||
             memoryMatrixSessions != null ||
             nBackSessions != null ||
             symbolSequenceSessions != null ||
             truthLiesSessions != null ||
             constraintPuzzleSessions != null ||
             codeBreakerSessions != null ||
             balanceLogicSessions != null ||
             orderPuzzleSessions != null ||
             deductionCardsSessions != null ||
             booleanChallengeSessions != null ||
             logicGatesSessions != null ||
             setTheorySessions != null ||
             shapeDeductionSessions != null ||
             riverCrossingSessions != null ||
             knightsTourSessions != null ||
             dominoLogicSessions != null ||
             ruleDiscoverySessions != null ||
             detectiveLogicSessions != null ||
             movingTargetSessions != null ||
             differenceHuntSessions != null ||
             symbolScannerSessions != null ||
             focusShiftSessions != null ||
             targetCountingSessions != null ||
             ignoreNoiseSessions != null ||
             selectiveAttentionSessions != null ||
             signalWatchSessions != null ||
             trailConnectSessions != null ||
             peripheralFocusSessions != null ||
             visualFilterSessions != null ||
             attentionSwitchSessions != null ||
             divisionMasterSessions != null ||
             numberBalanceSessions != null ||
             equationBuilderSessions != null ||
             missingNumberSessions != null ||
             mathSprintSessions != null ||
             fractionMatchSessions != null ||
             percentageChallengeSessions != null ||
             estimationSessions != null ||
             numberTowerSessions != null ||
             mentalArithmeticSessions != null ||
             numberSortingSessions != null ||
             targetNumberSessions != null ||
             primeHunterSessions != null ||
             mathMatrixSessions != null ||
             ratioPuzzleSessions != null ||
             arithmeticPathSessions != null ||
             financialMathSessions != null ||
             mirrorImageSessions != null ||
             paperFoldingSessions != null ||
             tangramSessions != null ||
             shapeAssemblySessions != null ||
             perspectiveMatchSessions != null ||
             threeDRotationSessions != null ||
             shadowMatchSessions != null ||
             blockConstructionSessions != null ||
             mazeNavigationSessions != null ||
             objectOrientationSessions != null ||
             spatialGridSessions != null ||
             shapeTransformationSessions != null ||
             isometricBuilderSessions != null ||
             colorRushSessions != null ||
             rapidSortingSessions != null ||
             symbolSprintSessions != null ||
             flashCompareSessions != null ||
             speedDecisionSessions != null ||
             numberRushSessions != null ||
             directionRushSessions != null ||
             reflexSwitchSessions != null ||
             colorPatternSessions != null ||
             rhythmPatternSessions != null ||
             symmetrySessions != null ||
             patternCompletionSessions != null ||
             mosaicMatchSessions != null ||
             fractalPatternSessions != null ||
             tilePatternSessions != null ||
             visualAnalogySessions != null ||
             gridTransformationSessions != null ||
             hiddenRuleSessions != null ||
             patternSortingSessions != null ||
             sequenceEvolutionSessions != null ||
             multiAttributeSessions != null ||
             pipeConnectSessions != null ||
             flowNetworkSessions != null ||
             sokobanSessions != null ||
             unblockSessions != null ||
             resourcePlannerSessions != null ||
             routeOptimizerSessions != null ||
             bridgeBuilderSessions != null ||
             circuitPuzzleSessions != null ||
             slidingPuzzleSessions != null ||
             trafficControlSessions != null ||
             gearPuzzleSessions != null ||
             chainReactionSessions != null ||
             limitedMovesSessions != null ||
             splitAttentionSessions != null ||
             airTrafficSessions != null ||
             trainDispatcherSessions != null ||
             kitchenManagerSessions != null ||
             dualArithmeticSessions != null ||
             signalManagerSessions != null ||
             memoryReactionSessions != null ||
             controlCenterSessions != null ||
             synonymMatchSessions != null ||
             antonymMatchSessions != null ||
             wordAssociationSessions != null ||
             sentenceOrderSessions != null ||
             missingWordSessions != null ||
             readingSprintSessions != null ||
             readingComprehensionSessions != null ||
             vocabularyRecallSessions != null ||
             spellingChallengeSessions != null ||
             grammarFixSessions != null ||
             wordCategoriesSessions != null ||
             verbalAnalogySessions != null ||
             contextCluesSessions != null ||
             wordGridSessions != null ||
             wordGuessSessions != null ||
             fourGroupsSessions != null ||
             brevitySessions != null ||
             wordLadderSessions != null ||
             letterHiveSessions != null ||
             miniCrosswordSessions != null ||
             themeSearchSessions != null ||
             nonogramSessions != null ||
             logicMinesSessions != null ||
             takuzuSessions != null ||
             futoshikiSessions != null ||
             skyscrapersSessions != null ||
             akariSessions != null ||
             kenKenSessions != null ||
             starBattleSessions != null ||
             mateInOneSessions != null ||
             lightsOutSessions != null ||
             tileMergeSessions != null ||
             dotEstimateSessions != null ||
             moreOrLessSessions != null ||
             makeTargetSessions != null ||
             pinballRecallSessions != null ||
             riverWatchSessions != null ||
             spatialMatchSessions != null ||
             noRepeatSessions != null ||
             drumBeatSessions != null ||
             towerStackSessions != null ||
             numberLinkSessions != null ||
             flightPathSessions != null ||
             garden != null ||
             progression != null ||
             additionAssessments != null ||
             appState != null,
       );

  ProgressBackup._(
    Iterable<ProgressEntry> entries,
    Iterable<LogicSession>? logicSessions,
    Iterable<ColorSession>? colorSessions,
    Iterable<AdditionSession>? additionSessions,
    Iterable<RotationSession>? rotationSessions,
    Iterable<ReactionSession>? reactionSessions,
    Iterable<WordSession>? wordSessions,
    Iterable<WaterSession>? waterSessions,
    Iterable<PatternSession>? patternSessions,
    Iterable<DualSession>? dualSessions,
    Iterable<SequenceSession>? sequenceSessions,
    Iterable<CardMatchSession>? cardMatchSessions,
    Iterable<NumberSequenceSession>? numberSequenceSessions,
    Iterable<OddOneOutSession>? oddOneOutSessions,
    Iterable<SudokuSession>? sudokuSessions,
    Iterable<FocusTargetSession>? focusTargetSessions,
    Iterable<VisualSearchSession>? visualSearchSessions,
    Iterable<SubtractionSession>? subtractionSessions,
    Iterable<MultiplicationSession>? multiplicationSessions,
    Iterable<CubeCountingSession>? cubeCountingSessions,
    Iterable<QuickMatchSession>? quickMatchSessions,
    Iterable<HanoiSession>? hanoiSessions,
    Iterable<ShapeSequenceSession>? shapeSequenceSessions,
    Iterable<TaskSwitchingSession>? taskSwitchingSessions,
    Iterable<AnagramSession>? anagramSessions,
    Iterable<ObjectRecallSession>? objectRecallSessions,
    Iterable<NumberRecallSession>? numberRecallSessions,
    Iterable<ColorRecallSession>? colorRecallSessions,
    Iterable<FaceNameSession>? faceNameSessions,
    Iterable<SoundMemorySession>? soundMemorySessions,
    Iterable<MemoryPathSession>? memoryPathSessions,
    Iterable<HiddenObjectsSession>? hiddenObjectsSessions,
    Iterable<FlashMemorySession>? flashMemorySessions,
    Iterable<ReverseSequenceSession>? reverseSequenceSessions,
    Iterable<SymbolRecallSession>? symbolRecallSessions,
    Iterable<StoryRecallSession>? storyRecallSessions,
    Iterable<WordRecallSession>? wordRecallSessions,
    Iterable<DualMemorySession>? dualMemorySessions,
    Iterable<VisualSnapshotSession>? visualSnapshotSessions,
    Iterable<LocationRecallSession>? locationRecallSessions,
    Iterable<MemoryMatrixSession>? memoryMatrixSessions,
    Iterable<NBackSession>? nBackSessions,
    Iterable<SymbolSequenceSession>? symbolSequenceSessions,
    Iterable<TruthLiesSession>? truthLiesSessions,
    Iterable<ConstraintPuzzleSession>? constraintPuzzleSessions,
    Iterable<CodeBreakerSession>? codeBreakerSessions,
    Iterable<BalanceLogicSession>? balanceLogicSessions,
    Iterable<OrderPuzzleSession>? orderPuzzleSessions,
    Iterable<DeductionCardsSession>? deductionCardsSessions,
    Iterable<BooleanChallengeSession>? booleanChallengeSessions,
    Iterable<LogicGatesSession>? logicGatesSessions,
    Iterable<SetTheorySession>? setTheorySessions,
    Iterable<ShapeDeductionSession>? shapeDeductionSessions,
    Iterable<RiverCrossingSession>? riverCrossingSessions,
    Iterable<KnightsTourSession>? knightsTourSessions,
    Iterable<DominoLogicSession>? dominoLogicSessions,
    Iterable<RuleDiscoverySession>? ruleDiscoverySessions,
    Iterable<DetectiveLogicSession>? detectiveLogicSessions,
    Iterable<MovingTargetSession>? movingTargetSessions,
    Iterable<DifferenceHuntSession>? differenceHuntSessions,
    Iterable<SymbolScannerSession>? symbolScannerSessions,
    Iterable<FocusShiftSession>? focusShiftSessions,
    Iterable<TargetCountingSession>? targetCountingSessions,
    Iterable<IgnoreNoiseSession>? ignoreNoiseSessions,
    Iterable<SelectiveAttentionSession>? selectiveAttentionSessions,
    Iterable<SignalWatchSession>? signalWatchSessions,
    Iterable<TrailConnectSession>? trailConnectSessions,
    Iterable<PeripheralFocusSession>? peripheralFocusSessions,
    Iterable<VisualFilterSession>? visualFilterSessions,
    Iterable<AttentionSwitchSession>? attentionSwitchSessions,
    Iterable<DivisionMasterSession>? divisionMasterSessions,
    Iterable<NumberBalanceSession>? numberBalanceSessions,
    Iterable<EquationBuilderSession>? equationBuilderSessions,
    Iterable<MissingNumberSession>? missingNumberSessions,
    Iterable<MathSprintSession>? mathSprintSessions,
    Iterable<FractionMatchSession>? fractionMatchSessions,
    Iterable<PercentageChallengeSession>? percentageChallengeSessions,
    Iterable<EstimationSession>? estimationSessions,
    Iterable<NumberTowerSession>? numberTowerSessions,
    Iterable<MentalArithmeticSession>? mentalArithmeticSessions,
    Iterable<NumberSortingSession>? numberSortingSessions,
    Iterable<TargetNumberSession>? targetNumberSessions,
    Iterable<PrimeHunterSession>? primeHunterSessions,
    Iterable<MathMatrixSession>? mathMatrixSessions,
    Iterable<RatioPuzzleSession>? ratioPuzzleSessions,
    Iterable<ArithmeticPathSession>? arithmeticPathSessions,
    Iterable<FinancialMathSession>? financialMathSessions,
    Iterable<MirrorImageSession>? mirrorImageSessions,
    Iterable<PaperFoldingSession>? paperFoldingSessions,
    Iterable<TangramSession>? tangramSessions,
    Iterable<ShapeAssemblySession>? shapeAssemblySessions,
    Iterable<PerspectiveMatchSession>? perspectiveMatchSessions,
    Iterable<ThreeDRotationSession>? threeDRotationSessions,
    Iterable<ShadowMatchSession>? shadowMatchSessions,
    Iterable<BlockConstructionSession>? blockConstructionSessions,
    Iterable<MazeNavigationSession>? mazeNavigationSessions,
    Iterable<ObjectOrientationSession>? objectOrientationSessions,
    Iterable<SpatialGridSession>? spatialGridSessions,
    Iterable<ShapeTransformationSession>? shapeTransformationSessions,
    Iterable<IsometricBuilderSession>? isometricBuilderSessions,
    Iterable<ColorRushSession>? colorRushSessions,
    Iterable<RapidSortingSession>? rapidSortingSessions,
    Iterable<SymbolSprintSession>? symbolSprintSessions,
    Iterable<FlashCompareSession>? flashCompareSessions,
    Iterable<SpeedDecisionSession>? speedDecisionSessions,
    Iterable<NumberRushSession>? numberRushSessions,
    Iterable<DirectionRushSession>? directionRushSessions,
    Iterable<ReflexSwitchSession>? reflexSwitchSessions,
    Iterable<ColorPatternSession>? colorPatternSessions,
    Iterable<RhythmPatternSession>? rhythmPatternSessions,
    Iterable<SymmetrySession>? symmetrySessions,
    Iterable<PatternCompletionSession>? patternCompletionSessions,
    Iterable<MosaicMatchSession>? mosaicMatchSessions,
    Iterable<FractalPatternSession>? fractalPatternSessions,
    Iterable<TilePatternSession>? tilePatternSessions,
    Iterable<VisualAnalogySession>? visualAnalogySessions,
    Iterable<GridTransformationSession>? gridTransformationSessions,
    Iterable<HiddenRuleSession>? hiddenRuleSessions,
    Iterable<PatternSortingSession>? patternSortingSessions,
    Iterable<SequenceEvolutionSession>? sequenceEvolutionSessions,
    Iterable<MultiAttributeSession>? multiAttributeSessions,
    Iterable<PipeConnectSession>? pipeConnectSessions,
    Iterable<FlowNetworkSession>? flowNetworkSessions,
    Iterable<SokobanSession>? sokobanSessions,
    Iterable<UnblockSession>? unblockSessions,
    Iterable<ResourcePlannerSession>? resourcePlannerSessions,
    Iterable<RouteOptimizerSession>? routeOptimizerSessions,
    Iterable<BridgeBuilderSession>? bridgeBuilderSessions,
    Iterable<CircuitPuzzleSession>? circuitPuzzleSessions,
    Iterable<SlidingPuzzleSession>? slidingPuzzleSessions,
    Iterable<TrafficControlSession>? trafficControlSessions,
    Iterable<GearPuzzleSession>? gearPuzzleSessions,
    Iterable<ChainReactionSession>? chainReactionSessions,
    Iterable<LimitedMovesSession>? limitedMovesSessions,
    Iterable<SplitAttentionSession>? splitAttentionSessions,
    Iterable<AirTrafficSession>? airTrafficSessions,
    Iterable<TrainDispatcherSession>? trainDispatcherSessions,
    Iterable<KitchenManagerSession>? kitchenManagerSessions,
    Iterable<DualArithmeticSession>? dualArithmeticSessions,
    Iterable<SignalManagerSession>? signalManagerSessions,
    Iterable<MemoryReactionSession>? memoryReactionSessions,
    Iterable<ControlCenterSession>? controlCenterSessions,
    Iterable<SynonymMatchSession>? synonymMatchSessions,
    Iterable<AntonymMatchSession>? antonymMatchSessions,
    Iterable<WordAssociationSession>? wordAssociationSessions,
    Iterable<SentenceOrderSession>? sentenceOrderSessions,
    Iterable<MissingWordSession>? missingWordSessions,
    Iterable<ReadingSprintSession>? readingSprintSessions,
    Iterable<ReadingComprehensionSession>? readingComprehensionSessions,
    Iterable<VocabularyRecallSession>? vocabularyRecallSessions,
    Iterable<SpellingChallengeSession>? spellingChallengeSessions,
    Iterable<GrammarFixSession>? grammarFixSessions,
    Iterable<WordCategoriesSession>? wordCategoriesSessions,
    Iterable<VerbalAnalogySession>? verbalAnalogySessions,
    Iterable<ContextCluesSession>? contextCluesSessions,
    Iterable<WordGridSession>? wordGridSessions,
    Iterable<WordGuessSession>? wordGuessSessions,
    Iterable<FourGroupsSession>? fourGroupsSessions,
    Iterable<BrevitySession>? brevitySessions,
    Iterable<WordLadderSession>? wordLadderSessions,
    Iterable<LetterHiveSession>? letterHiveSessions,
    Iterable<MiniCrosswordSession>? miniCrosswordSessions,
    Iterable<ThemeSearchSession>? themeSearchSessions,
    Iterable<NonogramSession>? nonogramSessions,
    Iterable<LogicMinesSession>? logicMinesSessions,
    Iterable<TakuzuSession>? takuzuSessions,
    Iterable<FutoshikiSession>? futoshikiSessions,
    Iterable<SkyscrapersSession>? skyscrapersSessions,
    Iterable<AkariSession>? akariSessions,
    Iterable<KenKenSession>? kenKenSessions,
    Iterable<StarBattleSession>? starBattleSessions,
    Iterable<MateInOneSession>? mateInOneSessions,
    Iterable<LightsOutSession>? lightsOutSessions,
    Iterable<TileMergeSession>? tileMergeSessions,
    Iterable<DotEstimateSession>? dotEstimateSessions,
    Iterable<MoreOrLessSession>? moreOrLessSessions,
    Iterable<MakeTargetSession>? makeTargetSessions,
    Iterable<PinballRecallSession>? pinballRecallSessions,
    Iterable<RiverWatchSession>? riverWatchSessions,
    Iterable<SpatialMatchSession>? spatialMatchSessions,
    Iterable<NoRepeatSession>? noRepeatSessions,
    Iterable<DrumBeatSession>? drumBeatSessions,
    Iterable<TowerStackSession>? towerStackSessions,
    Iterable<NumberLinkSession>? numberLinkSessions,
    Iterable<FlightPathSession>? flightPathSessions, {
    required bool scoped,
    this.garden,
    this.progression,
    Iterable<AdditionSession>? additionAssessments,
    this.appState,
  }) : entries = List.unmodifiable(entries),
       additionAssessments = additionAssessments == null
           ? null
           : List.unmodifiable(additionAssessments),
       _scoped = scoped,
       storyRecallSessions = storyRecallSessions == null
           ? null
           : List.unmodifiable(storyRecallSessions),
       wordRecallSessions = wordRecallSessions == null
           ? null
           : List.unmodifiable(wordRecallSessions),
       dualMemorySessions = dualMemorySessions == null
           ? null
           : List.unmodifiable(dualMemorySessions),
       visualSnapshotSessions = visualSnapshotSessions == null
           ? null
           : List.unmodifiable(visualSnapshotSessions),
       locationRecallSessions = locationRecallSessions == null
           ? null
           : List.unmodifiable(locationRecallSessions),
       memoryMatrixSessions = memoryMatrixSessions == null
           ? null
           : List.unmodifiable(memoryMatrixSessions),
       nBackSessions = nBackSessions == null
           ? null
           : List.unmodifiable(nBackSessions),
       symbolSequenceSessions = symbolSequenceSessions == null
           ? null
           : List.unmodifiable(symbolSequenceSessions),
       truthLiesSessions = truthLiesSessions == null
           ? null
           : List.unmodifiable(truthLiesSessions),
       constraintPuzzleSessions = constraintPuzzleSessions == null
           ? null
           : List.unmodifiable(constraintPuzzleSessions),
       codeBreakerSessions = codeBreakerSessions == null
           ? null
           : List.unmodifiable(codeBreakerSessions),
       balanceLogicSessions = balanceLogicSessions == null
           ? null
           : List.unmodifiable(balanceLogicSessions),
       orderPuzzleSessions = orderPuzzleSessions == null
           ? null
           : List.unmodifiable(orderPuzzleSessions),
       deductionCardsSessions = deductionCardsSessions == null
           ? null
           : List.unmodifiable(deductionCardsSessions),
       booleanChallengeSessions = booleanChallengeSessions == null
           ? null
           : List.unmodifiable(booleanChallengeSessions),
       logicGatesSessions = logicGatesSessions == null
           ? null
           : List.unmodifiable(logicGatesSessions),
       setTheorySessions = setTheorySessions == null
           ? null
           : List.unmodifiable(setTheorySessions),
       shapeDeductionSessions = shapeDeductionSessions == null
           ? null
           : List.unmodifiable(shapeDeductionSessions),
       riverCrossingSessions = riverCrossingSessions == null
           ? null
           : List.unmodifiable(riverCrossingSessions),
       knightsTourSessions = knightsTourSessions == null
           ? null
           : List.unmodifiable(knightsTourSessions),
       dominoLogicSessions = dominoLogicSessions == null
           ? null
           : List.unmodifiable(dominoLogicSessions),
       ruleDiscoverySessions = ruleDiscoverySessions == null
           ? null
           : List.unmodifiable(ruleDiscoverySessions),
       detectiveLogicSessions = detectiveLogicSessions == null
           ? null
           : List.unmodifiable(detectiveLogicSessions),
       movingTargetSessions = movingTargetSessions == null
           ? null
           : List.unmodifiable(movingTargetSessions),
       differenceHuntSessions = differenceHuntSessions == null
           ? null
           : List.unmodifiable(differenceHuntSessions),
       symbolScannerSessions = symbolScannerSessions == null
           ? null
           : List.unmodifiable(symbolScannerSessions),
       focusShiftSessions = focusShiftSessions == null
           ? null
           : List.unmodifiable(focusShiftSessions),
       targetCountingSessions = targetCountingSessions == null
           ? null
           : List.unmodifiable(targetCountingSessions),
       ignoreNoiseSessions = ignoreNoiseSessions == null
           ? null
           : List.unmodifiable(ignoreNoiseSessions),
       selectiveAttentionSessions = selectiveAttentionSessions == null
           ? null
           : List.unmodifiable(selectiveAttentionSessions),
       signalWatchSessions = signalWatchSessions == null
           ? null
           : List.unmodifiable(signalWatchSessions),
       trailConnectSessions = trailConnectSessions == null
           ? null
           : List.unmodifiable(trailConnectSessions),
       peripheralFocusSessions = peripheralFocusSessions == null
           ? null
           : List.unmodifiable(peripheralFocusSessions),
       visualFilterSessions = visualFilterSessions == null
           ? null
           : List.unmodifiable(visualFilterSessions),
       attentionSwitchSessions = attentionSwitchSessions == null
           ? null
           : List.unmodifiable(attentionSwitchSessions),
       divisionMasterSessions = divisionMasterSessions == null
           ? null
           : List.unmodifiable(divisionMasterSessions),
       numberBalanceSessions = numberBalanceSessions == null
           ? null
           : List.unmodifiable(numberBalanceSessions),
       equationBuilderSessions = equationBuilderSessions == null
           ? null
           : List.unmodifiable(equationBuilderSessions),
       missingNumberSessions = missingNumberSessions == null
           ? null
           : List.unmodifiable(missingNumberSessions),
       mathSprintSessions = mathSprintSessions == null
           ? null
           : List.unmodifiable(mathSprintSessions),
       fractionMatchSessions = fractionMatchSessions == null
           ? null
           : List.unmodifiable(fractionMatchSessions),
       percentageChallengeSessions = percentageChallengeSessions == null
           ? null
           : List.unmodifiable(percentageChallengeSessions),
       estimationSessions = estimationSessions == null
           ? null
           : List.unmodifiable(estimationSessions),
       numberTowerSessions = numberTowerSessions == null
           ? null
           : List.unmodifiable(numberTowerSessions),
       mentalArithmeticSessions = mentalArithmeticSessions == null
           ? null
           : List.unmodifiable(mentalArithmeticSessions),
       numberSortingSessions = numberSortingSessions == null
           ? null
           : List.unmodifiable(numberSortingSessions),
       targetNumberSessions = targetNumberSessions == null
           ? null
           : List.unmodifiable(targetNumberSessions),
       primeHunterSessions = primeHunterSessions == null
           ? null
           : List.unmodifiable(primeHunterSessions),
       mathMatrixSessions = mathMatrixSessions == null
           ? null
           : List.unmodifiable(mathMatrixSessions),
       ratioPuzzleSessions = ratioPuzzleSessions == null
           ? null
           : List.unmodifiable(ratioPuzzleSessions),
       arithmeticPathSessions = arithmeticPathSessions == null
           ? null
           : List.unmodifiable(arithmeticPathSessions),
       financialMathSessions = financialMathSessions == null
           ? null
           : List.unmodifiable(financialMathSessions),
       mirrorImageSessions = mirrorImageSessions == null
           ? null
           : List.unmodifiable(mirrorImageSessions),
       paperFoldingSessions = paperFoldingSessions == null
           ? null
           : List.unmodifiable(paperFoldingSessions),
       tangramSessions = tangramSessions == null
           ? null
           : List.unmodifiable(tangramSessions),
       shapeAssemblySessions = shapeAssemblySessions == null
           ? null
           : List.unmodifiable(shapeAssemblySessions),
       perspectiveMatchSessions = perspectiveMatchSessions == null
           ? null
           : List.unmodifiable(perspectiveMatchSessions),
       threeDRotationSessions = threeDRotationSessions == null
           ? null
           : List.unmodifiable(threeDRotationSessions),
       shadowMatchSessions = shadowMatchSessions == null
           ? null
           : List.unmodifiable(shadowMatchSessions),
       blockConstructionSessions = blockConstructionSessions == null
           ? null
           : List.unmodifiable(blockConstructionSessions),
       mazeNavigationSessions = mazeNavigationSessions == null
           ? null
           : List.unmodifiable(mazeNavigationSessions),
       objectOrientationSessions = objectOrientationSessions == null
           ? null
           : List.unmodifiable(objectOrientationSessions),
       spatialGridSessions = spatialGridSessions == null
           ? null
           : List.unmodifiable(spatialGridSessions),
       shapeTransformationSessions = shapeTransformationSessions == null
           ? null
           : List.unmodifiable(shapeTransformationSessions),
       isometricBuilderSessions = isometricBuilderSessions == null
           ? null
           : List.unmodifiable(isometricBuilderSessions),
       colorRushSessions = colorRushSessions == null
           ? null
           : List.unmodifiable(colorRushSessions),
       rapidSortingSessions = rapidSortingSessions == null
           ? null
           : List.unmodifiable(rapidSortingSessions),
       symbolSprintSessions = symbolSprintSessions == null
           ? null
           : List.unmodifiable(symbolSprintSessions),
       flashCompareSessions = flashCompareSessions == null
           ? null
           : List.unmodifiable(flashCompareSessions),
       speedDecisionSessions = speedDecisionSessions == null
           ? null
           : List.unmodifiable(speedDecisionSessions),
       numberRushSessions = numberRushSessions == null
           ? null
           : List.unmodifiable(numberRushSessions),
       directionRushSessions = directionRushSessions == null
           ? null
           : List.unmodifiable(directionRushSessions),
       reflexSwitchSessions = reflexSwitchSessions == null
           ? null
           : List.unmodifiable(reflexSwitchSessions),
       colorPatternSessions = colorPatternSessions == null
           ? null
           : List.unmodifiable(colorPatternSessions),
       rhythmPatternSessions = rhythmPatternSessions == null
           ? null
           : List.unmodifiable(rhythmPatternSessions),
       symmetrySessions = symmetrySessions == null
           ? null
           : List.unmodifiable(symmetrySessions),
       patternCompletionSessions = patternCompletionSessions == null
           ? null
           : List.unmodifiable(patternCompletionSessions),
       mosaicMatchSessions = mosaicMatchSessions == null
           ? null
           : List.unmodifiable(mosaicMatchSessions),
       fractalPatternSessions = fractalPatternSessions == null
           ? null
           : List.unmodifiable(fractalPatternSessions),
       tilePatternSessions = tilePatternSessions == null
           ? null
           : List.unmodifiable(tilePatternSessions),
       visualAnalogySessions = visualAnalogySessions == null
           ? null
           : List.unmodifiable(visualAnalogySessions),
       gridTransformationSessions = gridTransformationSessions == null
           ? null
           : List.unmodifiable(gridTransformationSessions),
       hiddenRuleSessions = hiddenRuleSessions == null
           ? null
           : List.unmodifiable(hiddenRuleSessions),
       patternSortingSessions = patternSortingSessions == null
           ? null
           : List.unmodifiable(patternSortingSessions),
       sequenceEvolutionSessions = sequenceEvolutionSessions == null
           ? null
           : List.unmodifiable(sequenceEvolutionSessions),
       multiAttributeSessions = multiAttributeSessions == null
           ? null
           : List.unmodifiable(multiAttributeSessions),
       pipeConnectSessions = pipeConnectSessions == null
           ? null
           : List.unmodifiable(pipeConnectSessions),
       flowNetworkSessions = flowNetworkSessions == null
           ? null
           : List.unmodifiable(flowNetworkSessions),
       sokobanSessions = sokobanSessions == null
           ? null
           : List.unmodifiable(sokobanSessions),
       unblockSessions = unblockSessions == null
           ? null
           : List.unmodifiable(unblockSessions),
       resourcePlannerSessions = resourcePlannerSessions == null
           ? null
           : List.unmodifiable(resourcePlannerSessions),
       routeOptimizerSessions = routeOptimizerSessions == null
           ? null
           : List.unmodifiable(routeOptimizerSessions),
       bridgeBuilderSessions = bridgeBuilderSessions == null
           ? null
           : List.unmodifiable(bridgeBuilderSessions),
       circuitPuzzleSessions = circuitPuzzleSessions == null
           ? null
           : List.unmodifiable(circuitPuzzleSessions),
       slidingPuzzleSessions = slidingPuzzleSessions == null
           ? null
           : List.unmodifiable(slidingPuzzleSessions),
       trafficControlSessions = trafficControlSessions == null
           ? null
           : List.unmodifiable(trafficControlSessions),
       gearPuzzleSessions = gearPuzzleSessions == null
           ? null
           : List.unmodifiable(gearPuzzleSessions),
       chainReactionSessions = chainReactionSessions == null
           ? null
           : List.unmodifiable(chainReactionSessions),
       limitedMovesSessions = limitedMovesSessions == null
           ? null
           : List.unmodifiable(limitedMovesSessions),
       splitAttentionSessions = splitAttentionSessions == null
           ? null
           : List.unmodifiable(splitAttentionSessions),
       airTrafficSessions = airTrafficSessions == null
           ? null
           : List.unmodifiable(airTrafficSessions),
       trainDispatcherSessions = trainDispatcherSessions == null
           ? null
           : List.unmodifiable(trainDispatcherSessions),
       kitchenManagerSessions = kitchenManagerSessions == null
           ? null
           : List.unmodifiable(kitchenManagerSessions),
       dualArithmeticSessions = dualArithmeticSessions == null
           ? null
           : List.unmodifiable(dualArithmeticSessions),
       signalManagerSessions = signalManagerSessions == null
           ? null
           : List.unmodifiable(signalManagerSessions),
       memoryReactionSessions = memoryReactionSessions == null
           ? null
           : List.unmodifiable(memoryReactionSessions),
       controlCenterSessions = controlCenterSessions == null
           ? null
           : List.unmodifiable(controlCenterSessions),
       synonymMatchSessions = synonymMatchSessions == null
           ? null
           : List.unmodifiable(synonymMatchSessions),
       antonymMatchSessions = antonymMatchSessions == null
           ? null
           : List.unmodifiable(antonymMatchSessions),
       wordAssociationSessions = wordAssociationSessions == null
           ? null
           : List.unmodifiable(wordAssociationSessions),
       sentenceOrderSessions = sentenceOrderSessions == null
           ? null
           : List.unmodifiable(sentenceOrderSessions),
       missingWordSessions = missingWordSessions == null
           ? null
           : List.unmodifiable(missingWordSessions),
       readingSprintSessions = readingSprintSessions == null
           ? null
           : List.unmodifiable(readingSprintSessions),
       readingComprehensionSessions = readingComprehensionSessions == null
           ? null
           : List.unmodifiable(readingComprehensionSessions),
       vocabularyRecallSessions = vocabularyRecallSessions == null
           ? null
           : List.unmodifiable(vocabularyRecallSessions),
       spellingChallengeSessions = spellingChallengeSessions == null
           ? null
           : List.unmodifiable(spellingChallengeSessions),
       grammarFixSessions = grammarFixSessions == null
           ? null
           : List.unmodifiable(grammarFixSessions),
       wordCategoriesSessions = wordCategoriesSessions == null
           ? null
           : List.unmodifiable(wordCategoriesSessions),
       verbalAnalogySessions = verbalAnalogySessions == null
           ? null
           : List.unmodifiable(verbalAnalogySessions),
       contextCluesSessions = contextCluesSessions == null
           ? null
           : List.unmodifiable(contextCluesSessions),
       wordGridSessions = wordGridSessions == null
           ? null
           : List.unmodifiable(wordGridSessions),
       wordGuessSessions = wordGuessSessions == null
           ? null
           : List.unmodifiable(wordGuessSessions),
       fourGroupsSessions = fourGroupsSessions == null
           ? null
           : List.unmodifiable(fourGroupsSessions),
       brevitySessions = brevitySessions == null
           ? null
           : List.unmodifiable(brevitySessions),
       wordLadderSessions = wordLadderSessions == null
           ? null
           : List.unmodifiable(wordLadderSessions),
       letterHiveSessions = letterHiveSessions == null
           ? null
           : List.unmodifiable(letterHiveSessions),
       miniCrosswordSessions = miniCrosswordSessions == null
           ? null
           : List.unmodifiable(miniCrosswordSessions),
       themeSearchSessions = themeSearchSessions == null
           ? null
           : List.unmodifiable(themeSearchSessions),
       nonogramSessions = nonogramSessions == null
           ? null
           : List.unmodifiable(nonogramSessions),
       logicMinesSessions = logicMinesSessions == null
           ? null
           : List.unmodifiable(logicMinesSessions),
       takuzuSessions = takuzuSessions == null
           ? null
           : List.unmodifiable(takuzuSessions),
       futoshikiSessions = futoshikiSessions == null
           ? null
           : List.unmodifiable(futoshikiSessions),
       skyscrapersSessions = skyscrapersSessions == null
           ? null
           : List.unmodifiable(skyscrapersSessions),
       akariSessions = akariSessions == null
           ? null
           : List.unmodifiable(akariSessions),
       kenKenSessions = kenKenSessions == null
           ? null
           : List.unmodifiable(kenKenSessions),
       starBattleSessions = starBattleSessions == null
           ? null
           : List.unmodifiable(starBattleSessions),
       mateInOneSessions = mateInOneSessions == null
           ? null
           : List.unmodifiable(mateInOneSessions),
       lightsOutSessions = lightsOutSessions == null
           ? null
           : List.unmodifiable(lightsOutSessions),
       tileMergeSessions = tileMergeSessions == null
           ? null
           : List.unmodifiable(tileMergeSessions),
       dotEstimateSessions = dotEstimateSessions == null
           ? null
           : List.unmodifiable(dotEstimateSessions),
       moreOrLessSessions = moreOrLessSessions == null
           ? null
           : List.unmodifiable(moreOrLessSessions),
       makeTargetSessions = makeTargetSessions == null
           ? null
           : List.unmodifiable(makeTargetSessions),
       pinballRecallSessions = pinballRecallSessions == null
           ? null
           : List.unmodifiable(pinballRecallSessions),
       riverWatchSessions = riverWatchSessions == null
           ? null
           : List.unmodifiable(riverWatchSessions),
       spatialMatchSessions = spatialMatchSessions == null
           ? null
           : List.unmodifiable(spatialMatchSessions),
       noRepeatSessions = noRepeatSessions == null
           ? null
           : List.unmodifiable(noRepeatSessions),
       drumBeatSessions = drumBeatSessions == null
           ? null
           : List.unmodifiable(drumBeatSessions),
       towerStackSessions = towerStackSessions == null
           ? null
           : List.unmodifiable(towerStackSessions),
       numberLinkSessions = numberLinkSessions == null
           ? null
           : List.unmodifiable(numberLinkSessions),
       flightPathSessions = flightPathSessions == null
           ? null
           : List.unmodifiable(flightPathSessions),
       symbolRecallSessions = symbolRecallSessions == null
           ? null
           : List.unmodifiable(symbolRecallSessions),
       reverseSequenceSessions = reverseSequenceSessions == null
           ? null
           : List.unmodifiable(reverseSequenceSessions),
       flashMemorySessions = flashMemorySessions == null
           ? null
           : List.unmodifiable(flashMemorySessions),
       hiddenObjectsSessions = hiddenObjectsSessions == null
           ? null
           : List.unmodifiable(hiddenObjectsSessions),
       memoryPathSessions = memoryPathSessions == null
           ? null
           : List.unmodifiable(memoryPathSessions),
       soundMemorySessions = soundMemorySessions == null
           ? null
           : List.unmodifiable(soundMemorySessions),
       faceNameSessions = faceNameSessions == null
           ? null
           : List.unmodifiable(faceNameSessions),
       colorRecallSessions = colorRecallSessions == null
           ? null
           : List.unmodifiable(colorRecallSessions),
       numberRecallSessions = numberRecallSessions == null
           ? null
           : List.unmodifiable(numberRecallSessions),
       objectRecallSessions = objectRecallSessions == null
           ? null
           : List.unmodifiable(objectRecallSessions),
       anagramSessions = anagramSessions == null
           ? null
           : List.unmodifiable(anagramSessions),
       taskSwitchingSessions = taskSwitchingSessions == null
           ? null
           : List.unmodifiable(taskSwitchingSessions),
       shapeSequenceSessions = shapeSequenceSessions == null
           ? null
           : List.unmodifiable(shapeSequenceSessions),
       hanoiSessions = hanoiSessions == null
           ? null
           : List.unmodifiable(hanoiSessions),
       quickMatchSessions = quickMatchSessions == null
           ? null
           : List.unmodifiable(quickMatchSessions),
       cubeCountingSessions = cubeCountingSessions == null
           ? null
           : List.unmodifiable(cubeCountingSessions),
       multiplicationSessions = multiplicationSessions == null
           ? null
           : List.unmodifiable(multiplicationSessions),
       subtractionSessions = subtractionSessions == null
           ? null
           : List.unmodifiable(subtractionSessions),
       visualSearchSessions = visualSearchSessions == null
           ? null
           : List.unmodifiable(visualSearchSessions),
       focusTargetSessions = focusTargetSessions == null
           ? null
           : List.unmodifiable(focusTargetSessions),
       sudokuSessions = sudokuSessions == null
           ? null
           : List.unmodifiable(sudokuSessions),
       oddOneOutSessions = oddOneOutSessions == null
           ? null
           : List.unmodifiable(oddOneOutSessions),
       numberSequenceSessions = numberSequenceSessions == null
           ? null
           : List.unmodifiable(numberSequenceSessions),
       cardMatchSessions = cardMatchSessions == null
           ? null
           : List.unmodifiable(cardMatchSessions),
       sequenceSessions = sequenceSessions == null
           ? null
           : List.unmodifiable(sequenceSessions),
       logicSessions = logicSessions == null
           ? null
           : List.unmodifiable(logicSessions),
       colorSessions = colorSessions == null
           ? null
           : List.unmodifiable(colorSessions),
       additionSessions = additionSessions == null
           ? null
           : List.unmodifiable(additionSessions),
       rotationSessions = rotationSessions == null
           ? null
           : List.unmodifiable(rotationSessions),
       reactionSessions = reactionSessions == null
           ? null
           : List.unmodifiable(reactionSessions),
       wordSessions = wordSessions == null
           ? null
           : List.unmodifiable(wordSessions),
       waterSessions = waterSessions == null
           ? null
           : List.unmodifiable(waterSessions),
       patternSessions = patternSessions == null
           ? null
           : List.unmodifiable(patternSessions),
       dualSessions = dualSessions == null
           ? null
           : List.unmodifiable(dualSessions) {
    if (!scoped && colorSessions != null && logicSessions == null) {
      throw ArgumentError('Version 3 backup must describe Logic Grid.');
    }
    if (_sessionCount + (this.additionAssessments?.length ?? 0) >
        maxSetSessions) {
      throw const BackupTooLarge();
    }
    final ids = <String>{};
    var activeCount = 0;
    for (final entry in this.entries) {
      if (!ids.add(entry.session.id)) {
        throw const FormatException('Duplicate backup session ID.');
      }
      final completedMs = entry.completedMs;
      if (completedMs == null) {
        activeCount++;
      } else if (completedMs < 0 || completedMs > 253402300799999) {
        throw const FormatException('Invalid completion time.');
      }
      if (entry.session.isComplete != (completedMs != null) ||
          activeCount > 1) {
        throw const FormatException('Invalid session state.');
      }
    }
    for (final sessions in _referenceGames.values) {
      _validateReference(sessions);
    }
    if (this.additionAssessments case final sessions?) {
      _validateReference(sessions);
      if (sessions.any(
        (session) =>
            session.tier != AdditionAssessment.tier || session.activeMs != null,
      )) {
        throw const FormatException(
          'Invalid arithmetic assessment checkpoint.',
        );
      }
    }
  }

  static void _validateReference(List<ReferenceSession> sessions) {
    var active = false;
    final ids = <String>{};
    for (final entry in sessions) {
      if (!ids.add(entry.id) || (entry.completedMs == null && active)) {
        throw const FormatException('Invalid reference backup rows.');
      }
      if (entry.completedMs == null) active = true;
    }
  }

  static const format = 'cognivia-progress';

  /// The version of a plain export (no app-state document).
  static const latestVersion = expandedCatalogVersion;

  /// The newest version this build reads and writes; exports carrying the
  /// app-state document use it.
  static const supportedVersion = appStateVersion;
  static const appStateVersion = 19;
  static const expandedCatalogVersion = 18;
  static const dualTimeVersion = 17;
  static const patternTimeVersion = 16;
  static const waterTimeVersion = 15;
  static const wordTimeVersion = 14;
  static const reactionTimeVersion = 13;
  static const rotationTimeVersion = 12;
  static const colorTimeVersion = 11;
  static const logicTimeVersion = 10;
  static const additionTimeVersion = 9;
  static const memoryTimeVersion = 8;
  static const assessmentVersion = 7;
  static const progressionVersion = 6;
  static const gardenVersion = 5;
  static const scopedVersion = 4;
  static const maxBytes = 4 * 1024 * 1024;
  static const maxSessions = 10000;

  /// Most sessions a multi-file backup set can carry.
  static const maxSetSessions = 100000;
  static const fileName = 'brainvolve-progress.json';
  static const _expansionGames = {
    SequenceDeck.gameId,
    CardMatchDeck.gameId,
    NumberSequenceDeck.gameId,
    OddOneOutDeck.gameId,
    SudokuPuzzle.gameId,
    FocusTargetDeck.gameId,
    VisualSearchDeck.gameId,
    SubtractionDeck.gameId,
    MultiplicationDeck.gameId,
    CubeCountingDeck.gameId,
    QuickMatchDeck.gameId,
    HanoiPuzzle.gameId,
    ShapeSequenceDeck.gameId,
    SwitchingDeck.gameId,
    AnagramDeck.gameId,
    ObjectRecallDeck.gameId,
    NumberRecallDeck.gameId,
    ColorRecallDeck.gameId,
    FaceNameDeck.gameId,
    SoundMemoryDeck.gameId,
    MemoryPathDeck.gameId,
    HiddenObjectsDeck.gameId,
    FlashMemoryDeck.gameId,
    ReverseSequenceDeck.gameId,
    SymbolRecallDeck.gameId,
    StoryRecallDeck.gameId,
    WordRecallDeck.gameId,
    DualMemoryDeck.gameId,
    VisualSnapshotDeck.gameId,
    LocationRecallDeck.gameId,
    MemoryMatrixDeck.gameId,
    NBackDeck.gameId,
    SymbolSequenceDeck.gameId,
    TruthLiesDeck.gameId,
    ConstraintPuzzleDeck.gameId,
    CodeBreakerDeck.gameId,
    BalanceLogicDeck.gameId,
    OrderPuzzleDeck.gameId,
    DeductionCardsDeck.gameId,
    BooleanChallengeDeck.gameId,
    LogicGatesDeck.gameId,
    SetTheoryDeck.gameId,
    ShapeDeductionDeck.gameId,
    RiverCrossingDeck.gameId,
    KnightsTourDeck.gameId,
    DominoLogicDeck.gameId,
    RuleDiscoveryDeck.gameId,
    DetectiveLogicDeck.gameId,
    MovingTargetDeck.gameId,
    DifferenceHuntDeck.gameId,
    SymbolScannerDeck.gameId,
    FocusShiftDeck.gameId,
    TargetCountingDeck.gameId,
    IgnoreNoiseDeck.gameId,
    SelectiveAttentionDeck.gameId,
    SignalWatchDeck.gameId,
    TrailConnectDeck.gameId,
    PeripheralFocusDeck.gameId,
    VisualFilterDeck.gameId,
    AttentionSwitchDeck.gameId,
    DivisionMasterDeck.gameId,
    NumberBalanceDeck.gameId,
    EquationBuilderDeck.gameId,
    MissingNumberDeck.gameId,
    MathSprintDeck.gameId,
    FractionMatchDeck.gameId,
    PercentageChallengeDeck.gameId,
    EstimationDeck.gameId,
    NumberTowerDeck.gameId,
    MentalArithmeticDeck.gameId,
    NumberSortingDeck.gameId,
    TargetNumberDeck.gameId,
    PrimeHunterDeck.gameId,
    MathMatrixDeck.gameId,
    RatioPuzzleDeck.gameId,
    ArithmeticPathDeck.gameId,
    FinancialMathDeck.gameId,
    MirrorImageDeck.gameId,
    PaperFoldingDeck.gameId,
    TangramDeck.gameId,
    ShapeAssemblyDeck.gameId,
    PerspectiveMatchDeck.gameId,
    ThreeDRotationDeck.gameId,
    ShadowMatchDeck.gameId,
    BlockConstructionDeck.gameId,
    MazeNavigationDeck.gameId,
    ObjectOrientationDeck.gameId,
    SpatialGridDeck.gameId,
    ShapeTransformationDeck.gameId,
    IsometricBuilderDeck.gameId,
    ColorRushDeck.gameId,
    RapidSortingDeck.gameId,
    SymbolSprintDeck.gameId,
    FlashCompareDeck.gameId,
    SpeedDecisionDeck.gameId,
    NumberRushDeck.gameId,
    DirectionRushDeck.gameId,
    ReflexSwitchDeck.gameId,
    ColorPatternDeck.gameId,
    RhythmPatternDeck.gameId,
    SymmetryDeck.gameId,
    PatternCompletionDeck.gameId,
    MosaicMatchDeck.gameId,
    FractalPatternDeck.gameId,
    TilePatternDeck.gameId,
    VisualAnalogyDeck.gameId,
    GridTransformationDeck.gameId,
    HiddenRuleDeck.gameId,
    PatternSortingDeck.gameId,
    SequenceEvolutionDeck.gameId,
    MultiAttributeDeck.gameId,
    PipeConnectDeck.gameId,
    FlowNetworkDeck.gameId,
    SokobanDeck.gameId,
    UnblockDeck.gameId,
    ResourcePlannerDeck.gameId,
    RouteOptimizerDeck.gameId,
    BridgeBuilderDeck.gameId,
    CircuitPuzzleDeck.gameId,
    SlidingPuzzleDeck.gameId,
    TrafficControlDeck.gameId,
    GearPuzzleDeck.gameId,
    ChainReactionDeck.gameId,
    LimitedMovesDeck.gameId,
    SplitAttentionDeck.gameId,
    AirTrafficDeck.gameId,
    TrainDispatcherDeck.gameId,
    KitchenManagerDeck.gameId,
    DualArithmeticDeck.gameId,
    SignalManagerDeck.gameId,
    MemoryReactionDeck.gameId,
    ControlCenterDeck.gameId,
    SynonymMatchDeck.gameId,
    AntonymMatchDeck.gameId,
    WordAssociationDeck.gameId,
    SentenceOrderDeck.gameId,
    MissingWordDeck.gameId,
    ReadingSprintDeck.gameId,
    ReadingComprehensionDeck.gameId,
    VocabularyRecallDeck.gameId,
    SpellingChallengeDeck.gameId,
    GrammarFixDeck.gameId,
    WordCategoriesDeck.gameId,
    VerbalAnalogyDeck.gameId,
    ContextCluesDeck.gameId,
    WordGridDeck.gameId,
    WordGuessDeck.gameId,
    FourGroupsDeck.gameId,
    BrevityDeck.gameId,
    WordLadderDeck.gameId,
    LetterHiveDeck.gameId,
    MiniCrosswordDeck.gameId,
    ThemeSearchDeck.gameId,
    NonogramDeck.gameId,
    LogicMinesDeck.gameId,
    TakuzuDeck.gameId,
    FutoshikiDeck.gameId,
    SkyscrapersDeck.gameId,
    AkariDeck.gameId,
    KenKenDeck.gameId,
    StarBattleDeck.gameId,
    MateInOneDeck.gameId,
    LightsOutDeck.gameId,
    TileMergeDeck.gameId,
    DotEstimateDeck.gameId,
    MoreOrLessDeck.gameId,
    MakeTargetDeck.gameId,
    PinballRecallDeck.gameId,
    RiverWatchDeck.gameId,
    SpatialMatchDeck.gameId,
    NoRepeatDeck.gameId,
    DrumBeatDeck.gameId,
    TowerStackDeck.gameId,
    NumberLinkDeck.gameId,
    FlightPathDeck.gameId,
  };
  static const supportedGames = {
    MemorySession.gameId,
    ..._expansionGames,
    LogicPuzzle.gameId,
    ColorConflictDeck.gameId,
    AdditionDeck.gameId,
    RotationPuzzle.gameId,
    ReactionPlan.gameId,
    WordBoard.gameId,
    WaterPuzzle.gameId,
    PatternPuzzle.gameId,
    DualRun.gameId,
  };

  final List<ProgressEntry> entries;
  final List<LogicSession>? logicSessions;
  final List<ColorSession>? colorSessions;
  final List<AdditionSession>? additionSessions;
  final List<RotationSession>? rotationSessions;
  final List<ReactionSession>? reactionSessions;
  final List<WordSession>? wordSessions;
  final List<WaterSession>? waterSessions;
  final List<PatternSession>? patternSessions;
  final List<DualSession>? dualSessions;
  final List<SequenceSession>? sequenceSessions;
  final List<CardMatchSession>? cardMatchSessions;
  final List<NumberSequenceSession>? numberSequenceSessions;
  final List<OddOneOutSession>? oddOneOutSessions;
  final List<SudokuSession>? sudokuSessions;
  final List<FocusTargetSession>? focusTargetSessions;
  final List<VisualSearchSession>? visualSearchSessions;
  final List<SubtractionSession>? subtractionSessions;
  final List<MultiplicationSession>? multiplicationSessions;
  final List<CubeCountingSession>? cubeCountingSessions;
  final List<QuickMatchSession>? quickMatchSessions;
  final List<HanoiSession>? hanoiSessions;
  final List<ShapeSequenceSession>? shapeSequenceSessions;
  final List<TaskSwitchingSession>? taskSwitchingSessions;
  final List<AnagramSession>? anagramSessions;
  final List<ObjectRecallSession>? objectRecallSessions;
  final List<NumberRecallSession>? numberRecallSessions;
  final List<ColorRecallSession>? colorRecallSessions;
  final List<FaceNameSession>? faceNameSessions;
  final List<SoundMemorySession>? soundMemorySessions;
  final List<MemoryPathSession>? memoryPathSessions;
  final List<HiddenObjectsSession>? hiddenObjectsSessions;
  final List<FlashMemorySession>? flashMemorySessions;
  final List<ReverseSequenceSession>? reverseSequenceSessions;
  final List<SymbolRecallSession>? symbolRecallSessions;
  final List<StoryRecallSession>? storyRecallSessions;
  final List<WordRecallSession>? wordRecallSessions;
  final List<DualMemorySession>? dualMemorySessions;
  final List<VisualSnapshotSession>? visualSnapshotSessions;
  final List<LocationRecallSession>? locationRecallSessions;
  final List<MemoryMatrixSession>? memoryMatrixSessions;
  final List<NBackSession>? nBackSessions;
  final List<SymbolSequenceSession>? symbolSequenceSessions;
  final List<TruthLiesSession>? truthLiesSessions;
  final List<ConstraintPuzzleSession>? constraintPuzzleSessions;
  final List<CodeBreakerSession>? codeBreakerSessions;
  final List<BalanceLogicSession>? balanceLogicSessions;
  final List<OrderPuzzleSession>? orderPuzzleSessions;
  final List<DeductionCardsSession>? deductionCardsSessions;
  final List<BooleanChallengeSession>? booleanChallengeSessions;
  final List<LogicGatesSession>? logicGatesSessions;
  final List<SetTheorySession>? setTheorySessions;
  final List<ShapeDeductionSession>? shapeDeductionSessions;
  final List<RiverCrossingSession>? riverCrossingSessions;
  final List<KnightsTourSession>? knightsTourSessions;
  final List<DominoLogicSession>? dominoLogicSessions;
  final List<RuleDiscoverySession>? ruleDiscoverySessions;
  final List<DetectiveLogicSession>? detectiveLogicSessions;
  final List<MovingTargetSession>? movingTargetSessions;
  final List<DifferenceHuntSession>? differenceHuntSessions;
  final List<SymbolScannerSession>? symbolScannerSessions;
  final List<FocusShiftSession>? focusShiftSessions;
  final List<TargetCountingSession>? targetCountingSessions;
  final List<IgnoreNoiseSession>? ignoreNoiseSessions;
  final List<SelectiveAttentionSession>? selectiveAttentionSessions;
  final List<SignalWatchSession>? signalWatchSessions;
  final List<TrailConnectSession>? trailConnectSessions;
  final List<PeripheralFocusSession>? peripheralFocusSessions;
  final List<VisualFilterSession>? visualFilterSessions;
  final List<AttentionSwitchSession>? attentionSwitchSessions;
  final List<DivisionMasterSession>? divisionMasterSessions;
  final List<NumberBalanceSession>? numberBalanceSessions;
  final List<EquationBuilderSession>? equationBuilderSessions;
  final List<MissingNumberSession>? missingNumberSessions;
  final List<MathSprintSession>? mathSprintSessions;
  final List<FractionMatchSession>? fractionMatchSessions;
  final List<PercentageChallengeSession>? percentageChallengeSessions;
  final List<EstimationSession>? estimationSessions;
  final List<NumberTowerSession>? numberTowerSessions;
  final List<MentalArithmeticSession>? mentalArithmeticSessions;
  final List<NumberSortingSession>? numberSortingSessions;
  final List<TargetNumberSession>? targetNumberSessions;
  final List<PrimeHunterSession>? primeHunterSessions;
  final List<MathMatrixSession>? mathMatrixSessions;
  final List<RatioPuzzleSession>? ratioPuzzleSessions;
  final List<ArithmeticPathSession>? arithmeticPathSessions;
  final List<FinancialMathSession>? financialMathSessions;
  final List<MirrorImageSession>? mirrorImageSessions;
  final List<PaperFoldingSession>? paperFoldingSessions;
  final List<TangramSession>? tangramSessions;
  final List<ShapeAssemblySession>? shapeAssemblySessions;
  final List<PerspectiveMatchSession>? perspectiveMatchSessions;
  final List<ThreeDRotationSession>? threeDRotationSessions;
  final List<ShadowMatchSession>? shadowMatchSessions;
  final List<BlockConstructionSession>? blockConstructionSessions;
  final List<MazeNavigationSession>? mazeNavigationSessions;
  final List<ObjectOrientationSession>? objectOrientationSessions;
  final List<SpatialGridSession>? spatialGridSessions;
  final List<ShapeTransformationSession>? shapeTransformationSessions;
  final List<IsometricBuilderSession>? isometricBuilderSessions;
  final List<ColorRushSession>? colorRushSessions;
  final List<RapidSortingSession>? rapidSortingSessions;
  final List<SymbolSprintSession>? symbolSprintSessions;
  final List<FlashCompareSession>? flashCompareSessions;
  final List<SpeedDecisionSession>? speedDecisionSessions;
  final List<NumberRushSession>? numberRushSessions;
  final List<DirectionRushSession>? directionRushSessions;
  final List<ReflexSwitchSession>? reflexSwitchSessions;
  final List<ColorPatternSession>? colorPatternSessions;
  final List<RhythmPatternSession>? rhythmPatternSessions;
  final List<SymmetrySession>? symmetrySessions;
  final List<PatternCompletionSession>? patternCompletionSessions;
  final List<MosaicMatchSession>? mosaicMatchSessions;
  final List<FractalPatternSession>? fractalPatternSessions;
  final List<TilePatternSession>? tilePatternSessions;
  final List<VisualAnalogySession>? visualAnalogySessions;
  final List<GridTransformationSession>? gridTransformationSessions;
  final List<HiddenRuleSession>? hiddenRuleSessions;
  final List<PatternSortingSession>? patternSortingSessions;
  final List<SequenceEvolutionSession>? sequenceEvolutionSessions;
  final List<MultiAttributeSession>? multiAttributeSessions;
  final List<PipeConnectSession>? pipeConnectSessions;
  final List<FlowNetworkSession>? flowNetworkSessions;
  final List<SokobanSession>? sokobanSessions;
  final List<UnblockSession>? unblockSessions;
  final List<ResourcePlannerSession>? resourcePlannerSessions;
  final List<RouteOptimizerSession>? routeOptimizerSessions;
  final List<BridgeBuilderSession>? bridgeBuilderSessions;
  final List<CircuitPuzzleSession>? circuitPuzzleSessions;
  final List<SlidingPuzzleSession>? slidingPuzzleSessions;
  final List<TrafficControlSession>? trafficControlSessions;
  final List<GearPuzzleSession>? gearPuzzleSessions;
  final List<ChainReactionSession>? chainReactionSessions;
  final List<LimitedMovesSession>? limitedMovesSessions;
  final List<SplitAttentionSession>? splitAttentionSessions;
  final List<AirTrafficSession>? airTrafficSessions;
  final List<TrainDispatcherSession>? trainDispatcherSessions;
  final List<KitchenManagerSession>? kitchenManagerSessions;
  final List<DualArithmeticSession>? dualArithmeticSessions;
  final List<SignalManagerSession>? signalManagerSessions;
  final List<MemoryReactionSession>? memoryReactionSessions;
  final List<ControlCenterSession>? controlCenterSessions;
  final List<SynonymMatchSession>? synonymMatchSessions;
  final List<AntonymMatchSession>? antonymMatchSessions;
  final List<WordAssociationSession>? wordAssociationSessions;
  final List<SentenceOrderSession>? sentenceOrderSessions;
  final List<MissingWordSession>? missingWordSessions;
  final List<ReadingSprintSession>? readingSprintSessions;
  final List<ReadingComprehensionSession>? readingComprehensionSessions;
  final List<VocabularyRecallSession>? vocabularyRecallSessions;
  final List<SpellingChallengeSession>? spellingChallengeSessions;
  final List<GrammarFixSession>? grammarFixSessions;
  final List<WordCategoriesSession>? wordCategoriesSessions;
  final List<VerbalAnalogySession>? verbalAnalogySessions;
  final List<ContextCluesSession>? contextCluesSessions;
  final List<WordGridSession>? wordGridSessions;
  final List<WordGuessSession>? wordGuessSessions;
  final List<FourGroupsSession>? fourGroupsSessions;
  final List<BrevitySession>? brevitySessions;
  final List<WordLadderSession>? wordLadderSessions;
  final List<LetterHiveSession>? letterHiveSessions;
  final List<MiniCrosswordSession>? miniCrosswordSessions;
  final List<ThemeSearchSession>? themeSearchSessions;
  final List<NonogramSession>? nonogramSessions;
  final List<LogicMinesSession>? logicMinesSessions;
  final List<TakuzuSession>? takuzuSessions;
  final List<FutoshikiSession>? futoshikiSessions;
  final List<SkyscrapersSession>? skyscrapersSessions;
  final List<AkariSession>? akariSessions;
  final List<KenKenSession>? kenKenSessions;
  final List<StarBattleSession>? starBattleSessions;
  final List<MateInOneSession>? mateInOneSessions;
  final List<LightsOutSession>? lightsOutSessions;
  final List<TileMergeSession>? tileMergeSessions;
  final List<DotEstimateSession>? dotEstimateSessions;
  final List<MoreOrLessSession>? moreOrLessSessions;
  final List<MakeTargetSession>? makeTargetSessions;
  final List<PinballRecallSession>? pinballRecallSessions;
  final List<RiverWatchSession>? riverWatchSessions;
  final List<SpatialMatchSession>? spatialMatchSessions;
  final List<NoRepeatSession>? noRepeatSessions;
  final List<DrumBeatSession>? drumBeatSessions;
  final List<TowerStackSession>? towerStackSessions;
  final List<NumberLinkSession>? numberLinkSessions;
  final List<FlightPathSession>? flightPathSessions;
  final GardenBackup? garden;
  final ProgressionBackup? progression;
  final List<AdditionSession>? additionAssessments;

  /// Level progress, favourites and comfort settings (v19).
  final AppStateBackup? appState;
  final bool _scoped;
  late final bool _hasMemoryTime = entries.any(
    (entry) => entry.session.activeMs != null,
  );
  late final bool _hasAdditionTime =
      additionSessions?.any((session) => session.activeMs != null) ?? false;
  late final bool _hasLogicTime =
      logicSessions?.any((session) => session.activeMs != null) ?? false;
  late final bool _hasColorTime =
      colorSessions?.any((session) => session.activeMs != null) ?? false;
  late final bool _hasRotationTime =
      rotationSessions?.any((session) => session.activeMs != null) ?? false;
  late final bool _hasReactionTime =
      reactionSessions?.any((session) => session.activeMs != null) ?? false;
  late final bool _hasWordTime =
      wordSessions?.any((session) => session.activeMs != null) ?? false;
  late final bool _hasWaterTime =
      waterSessions?.any((session) => session.activeMs != null) ?? false;
  late final bool _hasPatternTime =
      patternSessions?.any((session) => session.activeMs != null) ?? false;
  late final bool _hasDualTime =
      dualSessions?.any((session) => session.activeMs != null) ?? false;
  late final Map<String, List<ReferenceSession>> _referenceGames = {
    LogicPuzzle.gameId: ?logicSessions,
    ColorConflictDeck.gameId: ?colorSessions,
    AdditionDeck.gameId: ?additionSessions,
    RotationPuzzle.gameId: ?rotationSessions,
    ReactionPlan.gameId: ?reactionSessions,
    WordBoard.gameId: ?wordSessions,
    WaterPuzzle.gameId: ?waterSessions,
    PatternPuzzle.gameId: ?patternSessions,
    DualRun.gameId: ?dualSessions,
    SequenceDeck.gameId: ?sequenceSessions,
    CardMatchDeck.gameId: ?cardMatchSessions,
    NumberSequenceDeck.gameId: ?numberSequenceSessions,
    OddOneOutDeck.gameId: ?oddOneOutSessions,
    SudokuPuzzle.gameId: ?sudokuSessions,
    FocusTargetDeck.gameId: ?focusTargetSessions,
    VisualSearchDeck.gameId: ?visualSearchSessions,
    SubtractionDeck.gameId: ?subtractionSessions,
    MultiplicationDeck.gameId: ?multiplicationSessions,
    CubeCountingDeck.gameId: ?cubeCountingSessions,
    QuickMatchDeck.gameId: ?quickMatchSessions,
    HanoiPuzzle.gameId: ?hanoiSessions,
    ShapeSequenceDeck.gameId: ?shapeSequenceSessions,
    SwitchingDeck.gameId: ?taskSwitchingSessions,
    AnagramDeck.gameId: ?anagramSessions,
    ObjectRecallDeck.gameId: ?objectRecallSessions,
    NumberRecallDeck.gameId: ?numberRecallSessions,
    ColorRecallDeck.gameId: ?colorRecallSessions,
    FaceNameDeck.gameId: ?faceNameSessions,
    SoundMemoryDeck.gameId: ?soundMemorySessions,
    MemoryPathDeck.gameId: ?memoryPathSessions,
    HiddenObjectsDeck.gameId: ?hiddenObjectsSessions,
    FlashMemoryDeck.gameId: ?flashMemorySessions,
    ReverseSequenceDeck.gameId: ?reverseSequenceSessions,
    SymbolRecallDeck.gameId: ?symbolRecallSessions,
    StoryRecallDeck.gameId: ?storyRecallSessions,
    WordRecallDeck.gameId: ?wordRecallSessions,
    DualMemoryDeck.gameId: ?dualMemorySessions,
    VisualSnapshotDeck.gameId: ?visualSnapshotSessions,
    LocationRecallDeck.gameId: ?locationRecallSessions,
    MemoryMatrixDeck.gameId: ?memoryMatrixSessions,
    NBackDeck.gameId: ?nBackSessions,
    SymbolSequenceDeck.gameId: ?symbolSequenceSessions,
    TruthLiesDeck.gameId: ?truthLiesSessions,
    ConstraintPuzzleDeck.gameId: ?constraintPuzzleSessions,
    CodeBreakerDeck.gameId: ?codeBreakerSessions,
    BalanceLogicDeck.gameId: ?balanceLogicSessions,
    OrderPuzzleDeck.gameId: ?orderPuzzleSessions,
    DeductionCardsDeck.gameId: ?deductionCardsSessions,
    BooleanChallengeDeck.gameId: ?booleanChallengeSessions,
    LogicGatesDeck.gameId: ?logicGatesSessions,
    SetTheoryDeck.gameId: ?setTheorySessions,
    ShapeDeductionDeck.gameId: ?shapeDeductionSessions,
    RiverCrossingDeck.gameId: ?riverCrossingSessions,
    KnightsTourDeck.gameId: ?knightsTourSessions,
    DominoLogicDeck.gameId: ?dominoLogicSessions,
    RuleDiscoveryDeck.gameId: ?ruleDiscoverySessions,
    DetectiveLogicDeck.gameId: ?detectiveLogicSessions,
    MovingTargetDeck.gameId: ?movingTargetSessions,
    DifferenceHuntDeck.gameId: ?differenceHuntSessions,
    SymbolScannerDeck.gameId: ?symbolScannerSessions,
    FocusShiftDeck.gameId: ?focusShiftSessions,
    TargetCountingDeck.gameId: ?targetCountingSessions,
    IgnoreNoiseDeck.gameId: ?ignoreNoiseSessions,
    SelectiveAttentionDeck.gameId: ?selectiveAttentionSessions,
    SignalWatchDeck.gameId: ?signalWatchSessions,
    TrailConnectDeck.gameId: ?trailConnectSessions,
    PeripheralFocusDeck.gameId: ?peripheralFocusSessions,
    VisualFilterDeck.gameId: ?visualFilterSessions,
    AttentionSwitchDeck.gameId: ?attentionSwitchSessions,
    DivisionMasterDeck.gameId: ?divisionMasterSessions,
    NumberBalanceDeck.gameId: ?numberBalanceSessions,
    EquationBuilderDeck.gameId: ?equationBuilderSessions,
    MissingNumberDeck.gameId: ?missingNumberSessions,
    MathSprintDeck.gameId: ?mathSprintSessions,
    FractionMatchDeck.gameId: ?fractionMatchSessions,
    PercentageChallengeDeck.gameId: ?percentageChallengeSessions,
    EstimationDeck.gameId: ?estimationSessions,
    NumberTowerDeck.gameId: ?numberTowerSessions,
    MentalArithmeticDeck.gameId: ?mentalArithmeticSessions,
    NumberSortingDeck.gameId: ?numberSortingSessions,
    TargetNumberDeck.gameId: ?targetNumberSessions,
    PrimeHunterDeck.gameId: ?primeHunterSessions,
    MathMatrixDeck.gameId: ?mathMatrixSessions,
    RatioPuzzleDeck.gameId: ?ratioPuzzleSessions,
    ArithmeticPathDeck.gameId: ?arithmeticPathSessions,
    FinancialMathDeck.gameId: ?financialMathSessions,
    MirrorImageDeck.gameId: ?mirrorImageSessions,
    PaperFoldingDeck.gameId: ?paperFoldingSessions,
    TangramDeck.gameId: ?tangramSessions,
    ShapeAssemblyDeck.gameId: ?shapeAssemblySessions,
    PerspectiveMatchDeck.gameId: ?perspectiveMatchSessions,
    ThreeDRotationDeck.gameId: ?threeDRotationSessions,
    ShadowMatchDeck.gameId: ?shadowMatchSessions,
    BlockConstructionDeck.gameId: ?blockConstructionSessions,
    MazeNavigationDeck.gameId: ?mazeNavigationSessions,
    ObjectOrientationDeck.gameId: ?objectOrientationSessions,
    SpatialGridDeck.gameId: ?spatialGridSessions,
    ShapeTransformationDeck.gameId: ?shapeTransformationSessions,
    IsometricBuilderDeck.gameId: ?isometricBuilderSessions,
    ColorRushDeck.gameId: ?colorRushSessions,
    RapidSortingDeck.gameId: ?rapidSortingSessions,
    SymbolSprintDeck.gameId: ?symbolSprintSessions,
    FlashCompareDeck.gameId: ?flashCompareSessions,
    SpeedDecisionDeck.gameId: ?speedDecisionSessions,
    NumberRushDeck.gameId: ?numberRushSessions,
    DirectionRushDeck.gameId: ?directionRushSessions,
    ReflexSwitchDeck.gameId: ?reflexSwitchSessions,
    ColorPatternDeck.gameId: ?colorPatternSessions,
    RhythmPatternDeck.gameId: ?rhythmPatternSessions,
    SymmetryDeck.gameId: ?symmetrySessions,
    PatternCompletionDeck.gameId: ?patternCompletionSessions,
    MosaicMatchDeck.gameId: ?mosaicMatchSessions,
    FractalPatternDeck.gameId: ?fractalPatternSessions,
    TilePatternDeck.gameId: ?tilePatternSessions,
    VisualAnalogyDeck.gameId: ?visualAnalogySessions,
    GridTransformationDeck.gameId: ?gridTransformationSessions,
    HiddenRuleDeck.gameId: ?hiddenRuleSessions,
    PatternSortingDeck.gameId: ?patternSortingSessions,
    SequenceEvolutionDeck.gameId: ?sequenceEvolutionSessions,
    MultiAttributeDeck.gameId: ?multiAttributeSessions,
    PipeConnectDeck.gameId: ?pipeConnectSessions,
    FlowNetworkDeck.gameId: ?flowNetworkSessions,
    SokobanDeck.gameId: ?sokobanSessions,
    UnblockDeck.gameId: ?unblockSessions,
    ResourcePlannerDeck.gameId: ?resourcePlannerSessions,
    RouteOptimizerDeck.gameId: ?routeOptimizerSessions,
    BridgeBuilderDeck.gameId: ?bridgeBuilderSessions,
    CircuitPuzzleDeck.gameId: ?circuitPuzzleSessions,
    SlidingPuzzleDeck.gameId: ?slidingPuzzleSessions,
    TrafficControlDeck.gameId: ?trafficControlSessions,
    GearPuzzleDeck.gameId: ?gearPuzzleSessions,
    ChainReactionDeck.gameId: ?chainReactionSessions,
    LimitedMovesDeck.gameId: ?limitedMovesSessions,
    SplitAttentionDeck.gameId: ?splitAttentionSessions,
    AirTrafficDeck.gameId: ?airTrafficSessions,
    TrainDispatcherDeck.gameId: ?trainDispatcherSessions,
    KitchenManagerDeck.gameId: ?kitchenManagerSessions,
    DualArithmeticDeck.gameId: ?dualArithmeticSessions,
    SignalManagerDeck.gameId: ?signalManagerSessions,
    MemoryReactionDeck.gameId: ?memoryReactionSessions,
    ControlCenterDeck.gameId: ?controlCenterSessions,
    SynonymMatchDeck.gameId: ?synonymMatchSessions,
    AntonymMatchDeck.gameId: ?antonymMatchSessions,
    WordAssociationDeck.gameId: ?wordAssociationSessions,
    SentenceOrderDeck.gameId: ?sentenceOrderSessions,
    MissingWordDeck.gameId: ?missingWordSessions,
    ReadingSprintDeck.gameId: ?readingSprintSessions,
    ReadingComprehensionDeck.gameId: ?readingComprehensionSessions,
    VocabularyRecallDeck.gameId: ?vocabularyRecallSessions,
    SpellingChallengeDeck.gameId: ?spellingChallengeSessions,
    GrammarFixDeck.gameId: ?grammarFixSessions,
    WordCategoriesDeck.gameId: ?wordCategoriesSessions,
    VerbalAnalogyDeck.gameId: ?verbalAnalogySessions,
    ContextCluesDeck.gameId: ?contextCluesSessions,
    WordGridDeck.gameId: ?wordGridSessions,
    WordGuessDeck.gameId: ?wordGuessSessions,
    FourGroupsDeck.gameId: ?fourGroupsSessions,
    BrevityDeck.gameId: ?brevitySessions,
    WordLadderDeck.gameId: ?wordLadderSessions,
    LetterHiveDeck.gameId: ?letterHiveSessions,
    MiniCrosswordDeck.gameId: ?miniCrosswordSessions,
    ThemeSearchDeck.gameId: ?themeSearchSessions,
    NonogramDeck.gameId: ?nonogramSessions,
    LogicMinesDeck.gameId: ?logicMinesSessions,
    TakuzuDeck.gameId: ?takuzuSessions,
    FutoshikiDeck.gameId: ?futoshikiSessions,
    SkyscrapersDeck.gameId: ?skyscrapersSessions,
    AkariDeck.gameId: ?akariSessions,
    KenKenDeck.gameId: ?kenKenSessions,
    StarBattleDeck.gameId: ?starBattleSessions,
    MateInOneDeck.gameId: ?mateInOneSessions,
    LightsOutDeck.gameId: ?lightsOutSessions,
    TileMergeDeck.gameId: ?tileMergeSessions,
    DotEstimateDeck.gameId: ?dotEstimateSessions,
    MoreOrLessDeck.gameId: ?moreOrLessSessions,
    MakeTargetDeck.gameId: ?makeTargetSessions,
    PinballRecallDeck.gameId: ?pinballRecallSessions,
    RiverWatchDeck.gameId: ?riverWatchSessions,
    SpatialMatchDeck.gameId: ?spatialMatchSessions,
    NoRepeatDeck.gameId: ?noRepeatSessions,
    DrumBeatDeck.gameId: ?drumBeatSessions,
    TowerStackDeck.gameId: ?towerStackSessions,
    NumberLinkDeck.gameId: ?numberLinkSessions,
    FlightPathDeck.gameId: ?flightPathSessions,
  };

  int get version => appState != null
      ? appStateVersion
      : _referenceGames.keys.any(_expansionGames.contains)
      ? expandedCatalogVersion
      : _hasDualTime
      ? dualTimeVersion
      : _hasPatternTime
      ? patternTimeVersion
      : _hasWaterTime
      ? waterTimeVersion
      : _hasWordTime
      ? wordTimeVersion
      : _hasReactionTime
      ? reactionTimeVersion
      : _hasRotationTime
      ? rotationTimeVersion
      : _hasColorTime
      ? colorTimeVersion
      : _hasLogicTime
      ? logicTimeVersion
      : _hasAdditionTime
      ? additionTimeVersion
      : _hasMemoryTime
      ? memoryTimeVersion
      : additionAssessments != null
      ? assessmentVersion
      : progression != null
      ? progressionVersion
      : garden != null
      ? gardenVersion
      : _scoped
      ? scopedVersion
      : colorSessions != null
      ? 3
      : logicSessions != null
      ? 2
      : 1;

  Set<String> get coveredGames => {
    MemorySession.gameId,
    ..._referenceGames.keys,
  };

  bool get coversAllGames => coveredGames.length == supportedGames.length;

  ProgressEntry? get active =>
      entries.where((entry) => entry.completedMs == null).firstOrNull;

  int get activeCount =>
      (active == null ? 0 : 1) +
      _referenceGames.values
          .where(
            (sessions) =>
                sessions.any((session) => session.completedMs == null),
          )
          .length;

  int get _sessionCount => _referenceGames.values.fold(
    entries.length,
    (total, sessions) => total + sessions.length,
  );

  int get completedCount => _sessionCount - activeCount;

  /// Whether this backup fits in one file; otherwise use [ProgressBackupSet].
  bool get fitsSingleFile =>
      _sessionCount + (additionAssessments?.length ?? 0) <= maxSessions &&
      (progression?.rewards.length ?? 0) <=
          ProgressionBackup.maxSingleFileRecords &&
      (progression?.activities.length ?? 0) <=
          ProgressionBackup.maxSingleFileRecords;

  Uint8List encode() {
    if (!fitsSingleFile) throw const BackupTooLarge();
    final payload = _payload();
    final bytes = utf8.encode(
      jsonEncode({
        'format': format,
        'version': version,
        'sha256': sha256.convert(utf8.encode(payload)).toString(),
        'payload': payload,
      }),
    );
    if (bytes.length > maxBytes) throw const BackupTooLarge();
    return bytes;
  }

  String _payload() {
    final rows = [
      for (final entry in entries)
        {
          'game': MemorySession.gameId,
          'id': entry.session.id,
          'seed': entry.session.seed,
          'tier': entry.session.tier.name,
          'selfPaced': entry.session.selfPaced,
          'generatorVersion': MemoryBoard.generatorVersion,
          'scoreVersion': MemoryRoundResult.scoreVersion,
          'rounds': [
            for (final selection in entry.session.rounds)
              (selection.toList()..sort()),
          ],
          'completedMs': entry.completedMs,
          if (version >= memoryTimeVersion) 'activeMs': entry.session.activeMs,
        },
      for (final list in _referenceGames.values)
        for (final session in list) session.toRow(),
    ];
    final payload = jsonEncode(
      version >= scopedVersion
          ? {
              'games': coveredGames.toList(),
              'sessions': rows,
              if (garden case final document?) 'garden': document.toJson(),
              if (progression case final document?)
                'progression': document.toJson(),
              if (appState case final document?) 'appState': document.toJson(),
              if (additionAssessments case final sessions?)
                'assessment': {
                  'version': AdditionAssessment.version,
                  'sessions': [for (final session in sessions) session.toRow()],
                },
            }
          : rows,
    );
    return payload;
  }

  /// With [lenient], entries this app cannot read are left out and counted in
  /// [unreadable] instead of making the whole backup useless.
  static ProgressBackup decode(Uint8List bytes, {bool lenient = false}) {
    if (bytes.length > maxBytes) throw const BackupTooLarge();
    final envelope = _record(_decodeJson(utf8.decode(bytes)), const {
      'format',
      'version',
      'sha256',
      'payload',
    });
    final payload = envelope['payload'];
    final version = envelope['version'];
    if (envelope['format'] != format ||
        version is! int ||
        version < 1 ||
        version > supportedVersion ||
        payload is! String) {
      throw const FormatException('Unsupported backup format.');
    }
    if (sha256.convert(utf8.encode(payload)).toString() != envelope['sha256']) {
      throw const FormatException('Backup checksum mismatch.');
    }
    return _fromPayload(version, payload, maxSessions, lenient: lenient);
  }

  /// How many entries of the file this app could not read and left out.
  int get unreadable => _unreadable;
  var _unreadable = 0;

  static ProgressBackup _fromPayload(
    int version,
    String payload,
    int sessionLimit, {
    bool lenient = false,
  }) {
    try {
      return _readPayload(version, payload, sessionLimit);
    } on BackupTooLarge {
      rethrow;
    } on Object {
      final (:kept, :dropped) = lenient
          ? _readableParts(version, payload)
          : (kept: null, dropped: 0);
      if (kept == null) rethrow;
      return _readPayload(version, kept, sessionLimit).._unreadable = dropped;
    }
  }

  /// The payload without the entries that cannot be read on their own, or null
  /// when that would not help: one bad session must not take the player's
  /// whole progress with it. The checksum has already shown that the file is
  /// what the app wrote.
  static ({String? kept, int dropped}) _readableParts(
    int version,
    String payload,
  ) {
    const nothing = (kept: null, dropped: 0);
    if (version < expandedCatalogVersion) return nothing;
    final Map<String, dynamic> decoded;
    try {
      // Without the nesting limit, which is one more thing an entry can break.
      final value = jsonDecode(payload);
      if (value is! Map<String, dynamic> || value['sessions'] is! List) {
        return nothing;
      }
      decoded = value;
    } on FormatException {
      return nothing;
    }
    bool reads(Map<String, Object?> parts) {
      try {
        _readPayload(
          version,
          jsonEncode({'games': decoded['games'], 'sessions': [], ...parts}),
          maxSessions,
        );
        return true;
      } on Object {
        return false;
      }
    }

    // The frame itself, such as an unknown game in the list, has to be right.
    if (!reads(const {})) return nothing;
    var dropped = 0;
    final sessions = <Object?>[];
    for (final row in decoded['sessions'] as List) {
      if (reads({
        'sessions': [row],
      })) {
        sessions.add(row);
      } else {
        dropped++;
      }
    }
    final kept = <String, Object?>{
      'games': decoded['games'],
      'sessions': sessions,
    };
    for (final MapEntry(:key, :value) in decoded.entries) {
      if (kept.containsKey(key)) continue;
      if (reads({key: value})) {
        kept[key] = value;
      } else {
        dropped++;
      }
    }
    if (dropped == 0 || kept.length == 2 && sessions.isEmpty) return nothing;
    return (kept: jsonEncode(kept), dropped: dropped);
  }

  static ProgressBackup _readPayload(
    int version,
    String payload,
    int sessionLimit,
  ) {
    final decoded = _decodeJson(payload);
    final scoped = version >= scopedVersion;
    final GardenBackup? garden;
    final ProgressionBackup? progression;
    final List<AdditionSession>? additionAssessments;
    final AppStateBackup? appState;
    final Set<String> games;
    final Object? data;
    if (scoped) {
      final hasGarden =
          version == gardenVersion ||
          (version >= progressionVersion &&
              decoded is Map &&
              decoded.containsKey('garden'));
      final hasProgression =
          version == progressionVersion ||
          (version >= assessmentVersion &&
              decoded is Map &&
              decoded.containsKey('progression'));
      final hasAssessment =
          version == assessmentVersion ||
          (version >= memoryTimeVersion &&
              decoded is Map &&
              decoded.containsKey('assessment'));
      final hasAppState =
          version >= appStateVersion &&
          decoded is Map &&
          decoded.containsKey('appState');
      final scope = _record(decoded, {
        'games',
        'sessions',
        if (hasGarden) 'garden',
        if (hasProgression) 'progression',
        if (hasAssessment) 'assessment',
        if (hasAppState) 'appState',
      });
      appState = hasAppState ? AppStateBackup.decode(scope['appState']) : null;
      garden = hasGarden ? GardenBackup.decode(scope['garden']) : null;
      progression = hasProgression
          ? ProgressionBackup.decode(scope['progression'])
          : null;
      additionAssessments = hasAssessment
          ? _decodeAdditionAssessments(scope['assessment'])
          : null;
      final listed = scope['games'];
      if (listed is! List ||
          listed.length > supportedGames.length ||
          !listed.every(supportedGames.contains) ||
          listed.toSet().length != listed.length ||
          !listed.contains(MemorySession.gameId)) {
        throw const FormatException('Invalid backup game scope.');
      }
      games = listed.cast<String>().toSet();
      final expanded = games.any(_expansionGames.contains);
      // From v19 the version may rise for the app-state document alone.
      if (version < appStateVersion &&
          expanded != (version >= expandedCatalogVersion)) {
        throw const FormatException('Unexpected expansion game scope.');
      }
      data = scope['sessions'];
    } else {
      garden = null;
      progression = null;
      additionAssessments = null;
      appState = null;
      games = {
        MemorySession.gameId,
        if (version >= 2) LogicPuzzle.gameId,
        if (version >= 3) ColorConflictDeck.gameId,
      };
      data = decoded;
    }
    if (data is! List) throw const FormatException('Invalid backup rows.');
    if (data.length + (additionAssessments?.length ?? 0) > sessionLimit) {
      throw const BackupTooLarge();
    }

    final memory = <ProgressEntry>[];
    final logic = <LogicSession>[];
    final color = <ColorSession>[];
    final addition = <AdditionSession>[];
    final rotation = <RotationSession>[];
    final reaction = <ReactionSession>[];
    final words = <WordSession>[];
    final water = <WaterSession>[];
    final patterns = <PatternSession>[];
    final dual = <DualSession>[];
    final sequences = <SequenceSession>[];
    final cards = <CardMatchSession>[];
    final numbers = <NumberSequenceSession>[];
    final oddTiles = <OddOneOutSession>[];
    final sudokus = <SudokuSession>[];
    final focusTargets = <FocusTargetSession>[];
    final searches = <VisualSearchSession>[];
    final subtractions = <SubtractionSession>[];
    final products = <MultiplicationSession>[];
    final cubes = <CubeCountingSession>[];
    final quickMatches = <QuickMatchSession>[];
    final hanoi = <HanoiSession>[];
    final shapes = <ShapeSequenceSession>[];
    final switches = <TaskSwitchingSession>[];
    final anagrams = <AnagramSession>[];
    final recallObjects = <ObjectRecallSession>[];
    final recalledNumbers = <NumberRecallSession>[];
    final recalledColors = <ColorRecallSession>[];
    final faceNames = <FaceNameSession>[];
    final soundMemories = <SoundMemorySession>[];
    final memoryPaths = <MemoryPathSession>[];
    final hiddenObjects = <HiddenObjectsSession>[];
    final flashMemories = <FlashMemorySession>[];
    final reverseSequences = <ReverseSequenceSession>[];
    final symbolRecalls = <SymbolRecallSession>[];
    final storyRecalls = <StoryRecallSession>[];
    final wordRecalls = <WordRecallSession>[];
    final dualMemorySessions = <DualMemorySession>[];
    final visualSnapshots = <VisualSnapshotSession>[];
    final locationRecalls = <LocationRecallSession>[];
    final memoryMatrices = <MemoryMatrixSession>[];
    final nBackSessions = <NBackSession>[];
    final symbolSequenceSessions = <SymbolSequenceSession>[];
    final truthLiesSessions = <TruthLiesSession>[];
    final constraintPuzzleSessions = <ConstraintPuzzleSession>[];
    final codeBreakerSessions = <CodeBreakerSession>[];
    final balanceLogicSessions = <BalanceLogicSession>[];
    final orderPuzzleSessions = <OrderPuzzleSession>[];
    final deductionCardsSessions = <DeductionCardsSession>[];
    final booleanChallengeSessions = <BooleanChallengeSession>[];
    final logicGatesSessions = <LogicGatesSession>[];
    final setTheorySessions = <SetTheorySession>[];
    final shapeDeductionSessions = <ShapeDeductionSession>[];
    final riverCrossingSessions = <RiverCrossingSession>[];
    final knightsTourSessions = <KnightsTourSession>[];
    final dominoLogicSessions = <DominoLogicSession>[];
    final ruleDiscoverySessions = <RuleDiscoverySession>[];
    final detectiveLogicSessions = <DetectiveLogicSession>[];
    final movingTargetSessions = <MovingTargetSession>[];
    final differenceHuntSessions = <DifferenceHuntSession>[];
    final symbolScannerSessions = <SymbolScannerSession>[];
    final focusShiftSessions = <FocusShiftSession>[];
    final targetCountingSessions = <TargetCountingSession>[];
    final ignoreNoiseSessions = <IgnoreNoiseSession>[];
    final selectiveAttentionSessions = <SelectiveAttentionSession>[];
    final signalWatchSessions = <SignalWatchSession>[];
    final trailConnectSessions = <TrailConnectSession>[];
    final peripheralFocusSessions = <PeripheralFocusSession>[];
    final visualFilterSessions = <VisualFilterSession>[];
    final attentionSwitchSessions = <AttentionSwitchSession>[];
    final divisionMasterSessions = <DivisionMasterSession>[];
    final numberBalanceSessions = <NumberBalanceSession>[];
    final equationBuilderSessions = <EquationBuilderSession>[];
    final missingNumberSessions = <MissingNumberSession>[];
    final mathSprintSessions = <MathSprintSession>[];
    final fractionMatchSessions = <FractionMatchSession>[];
    final percentageChallengeSessions = <PercentageChallengeSession>[];
    final estimationSessions = <EstimationSession>[];
    final numberTowerSessions = <NumberTowerSession>[];
    final mentalArithmeticSessions = <MentalArithmeticSession>[];
    final numberSortingSessions = <NumberSortingSession>[];
    final targetNumberSessions = <TargetNumberSession>[];
    final primeHunterSessions = <PrimeHunterSession>[];
    final mathMatrixSessions = <MathMatrixSession>[];
    final ratioPuzzleSessions = <RatioPuzzleSession>[];
    final arithmeticPathSessions = <ArithmeticPathSession>[];
    final financialMathSessions = <FinancialMathSession>[];
    final mirrorImageSessions = <MirrorImageSession>[];
    final paperFoldingSessions = <PaperFoldingSession>[];
    final tangramSessions = <TangramSession>[];
    final shapeAssemblySessions = <ShapeAssemblySession>[];
    final perspectiveMatchSessions = <PerspectiveMatchSession>[];
    final threeDRotationSessions = <ThreeDRotationSession>[];
    final shadowMatchSessions = <ShadowMatchSession>[];
    final blockConstructionSessions = <BlockConstructionSession>[];
    final mazeNavigationSessions = <MazeNavigationSession>[];
    final objectOrientationSessions = <ObjectOrientationSession>[];
    final spatialGridSessions = <SpatialGridSession>[];
    final shapeTransformationSessions = <ShapeTransformationSession>[];
    final isometricBuilderSessions = <IsometricBuilderSession>[];
    final colorRushSessions = <ColorRushSession>[];
    final rapidSortingSessions = <RapidSortingSession>[];
    final symbolSprintSessions = <SymbolSprintSession>[];
    final flashCompareSessions = <FlashCompareSession>[];
    final speedDecisionSessions = <SpeedDecisionSession>[];
    final numberRushSessions = <NumberRushSession>[];
    final directionRushSessions = <DirectionRushSession>[];
    final reflexSwitchSessions = <ReflexSwitchSession>[];
    final colorPatternSessions = <ColorPatternSession>[];
    final rhythmPatternSessions = <RhythmPatternSession>[];
    final symmetrySessions = <SymmetrySession>[];
    final patternCompletionSessions = <PatternCompletionSession>[];
    final mosaicMatchSessions = <MosaicMatchSession>[];
    final fractalPatternSessions = <FractalPatternSession>[];
    final tilePatternSessions = <TilePatternSession>[];
    final visualAnalogySessions = <VisualAnalogySession>[];
    final gridTransformationSessions = <GridTransformationSession>[];
    final hiddenRuleSessions = <HiddenRuleSession>[];
    final patternSortingSessions = <PatternSortingSession>[];
    final sequenceEvolutionSessions = <SequenceEvolutionSession>[];
    final multiAttributeSessions = <MultiAttributeSession>[];
    final pipeConnectSessions = <PipeConnectSession>[];
    final flowNetworkSessions = <FlowNetworkSession>[];
    final sokobanSessions = <SokobanSession>[];
    final unblockSessions = <UnblockSession>[];
    final resourcePlannerSessions = <ResourcePlannerSession>[];
    final routeOptimizerSessions = <RouteOptimizerSession>[];
    final bridgeBuilderSessions = <BridgeBuilderSession>[];
    final circuitPuzzleSessions = <CircuitPuzzleSession>[];
    final slidingPuzzleSessions = <SlidingPuzzleSession>[];
    final trafficControlSessions = <TrafficControlSession>[];
    final gearPuzzleSessions = <GearPuzzleSession>[];
    final chainReactionSessions = <ChainReactionSession>[];
    final limitedMovesSessions = <LimitedMovesSession>[];
    final splitAttentionSessions = <SplitAttentionSession>[];
    final airTrafficSessions = <AirTrafficSession>[];
    final trainDispatcherSessions = <TrainDispatcherSession>[];
    final kitchenManagerSessions = <KitchenManagerSession>[];
    final dualArithmeticSessions = <DualArithmeticSession>[];
    final signalManagerSessions = <SignalManagerSession>[];
    final memoryReactionSessions = <MemoryReactionSession>[];
    final controlCenterSessions = <ControlCenterSession>[];
    final synonymMatchSessions = <SynonymMatchSession>[];
    final antonymMatchSessions = <AntonymMatchSession>[];
    final wordAssociationSessions = <WordAssociationSession>[];
    final sentenceOrderSessions = <SentenceOrderSession>[];
    final missingWordSessions = <MissingWordSession>[];
    final readingSprintSessions = <ReadingSprintSession>[];
    final readingComprehensionSessions = <ReadingComprehensionSession>[];
    final vocabularyRecallSessions = <VocabularyRecallSession>[];
    final spellingChallengeSessions = <SpellingChallengeSession>[];
    final grammarFixSessions = <GrammarFixSession>[];
    final wordCategoriesSessions = <WordCategoriesSession>[];
    final verbalAnalogySessions = <VerbalAnalogySession>[];
    final contextCluesSessions = <ContextCluesSession>[];
    final wordGridSessions = <WordGridSession>[];
    final wordGuessSessions = <WordGuessSession>[];
    final fourGroupsSessions = <FourGroupsSession>[];
    final brevitySessions = <BrevitySession>[];
    final wordLadderSessions = <WordLadderSession>[];
    final letterHiveSessions = <LetterHiveSession>[];
    final miniCrosswordSessions = <MiniCrosswordSession>[];
    final themeSearchSessions = <ThemeSearchSession>[];
    final nonogramSessions = <NonogramSession>[];
    final logicMinesSessions = <LogicMinesSession>[];
    final takuzuSessions = <TakuzuSession>[];
    final futoshikiSessions = <FutoshikiSession>[];
    final skyscrapersSessions = <SkyscrapersSession>[];
    final akariSessions = <AkariSession>[];
    final kenKenSessions = <KenKenSession>[];
    final starBattleSessions = <StarBattleSession>[];
    final mateInOneSessions = <MateInOneSession>[];
    final lightsOutSessions = <LightsOutSession>[];
    final tileMergeSessions = <TileMergeSession>[];
    final dotEstimateSessions = <DotEstimateSession>[];
    final moreOrLessSessions = <MoreOrLessSession>[];
    final makeTargetSessions = <MakeTargetSession>[];
    final pinballRecallSessions = <PinballRecallSession>[];
    final riverWatchSessions = <RiverWatchSession>[];
    final spatialMatchSessions = <SpatialMatchSession>[];
    final noRepeatSessions = <NoRepeatSession>[];
    final drumBeatSessions = <DrumBeatSession>[];
    final towerStackSessions = <TowerStackSession>[];
    final numberLinkSessions = <NumberLinkSession>[];
    final flightPathSessions = <FlightPathSession>[];
    for (final value in data) {
      if (value is! Map<String, dynamic> || !games.contains(value['game'])) {
        throw const FormatException('Backup row is outside the game scope.');
      }
      if (value['game'] == LogicPuzzle.gameId) {
        if (version < logicTimeVersion && value.containsKey('activeMs')) {
          throw const FormatException('Unsupported Logic Grid time in backup.');
        }
        logic.add(LogicSession.decode(value));
        continue;
      }
      if (value['game'] == ColorConflictDeck.gameId) {
        if (version < colorTimeVersion && value.containsKey('activeMs')) {
          throw const FormatException(
            'Unsupported Color Conflict time in backup.',
          );
        }
        color.add(ColorSession.decode(value));
        continue;
      }
      if (value['game'] == AdditionDeck.gameId) {
        if (version < additionTimeVersion && value.containsKey('activeMs')) {
          throw const FormatException(
            'Unsupported Quick Addition time in backup.',
          );
        }
        addition.add(AdditionSession.decode(value));
        continue;
      }
      if (value['game'] == RotationPuzzle.gameId) {
        if (version < rotationTimeVersion && value.containsKey('activeMs')) {
          throw const FormatException('Unexpected Mental Rotation time scope.');
        }
        rotation.add(RotationSession.decode(value));
        continue;
      }
      if (value['game'] == ReactionPlan.gameId) {
        if (version < reactionTimeVersion && value.containsKey('activeMs')) {
          throw const FormatException('Unexpected Reaction Tap time scope.');
        }
        reaction.add(ReactionSession.decode(value));
        continue;
      }
      if (value['game'] == WordBoard.gameId) {
        if (version < wordTimeVersion && value.containsKey('activeMs')) {
          throw const FormatException('Unexpected Word Builder time scope.');
        }
        words.add(WordSession.decode(value));
        continue;
      }
      if (value['game'] == WaterPuzzle.gameId) {
        if (version < waterTimeVersion && value.containsKey('activeMs')) {
          throw const FormatException('Unexpected Water Sort time scope.');
        }
        water.add(WaterSession.decode(value));
        continue;
      }
      if (value['game'] == PatternPuzzle.gameId) {
        if (version < patternTimeVersion && value.containsKey('activeMs')) {
          throw const FormatException('Unexpected Pattern Matrix time scope.');
        }
        patterns.add(PatternSession.decode(value));
        continue;
      }
      if (value['game'] == DualRun.gameId) {
        if (version < dualTimeVersion && value.containsKey('activeMs')) {
          throw const FormatException('Unexpected Dual Task time scope.');
        }
        dual.add(DualSession.decode(value));
        continue;
      }
      if (value['game'] == SequenceDeck.gameId) {
        sequences.add(SequenceSession.decode(value));
        continue;
      }
      if (value['game'] == CardMatchDeck.gameId) {
        cards.add(CardMatchSession.decode(value));
        continue;
      }
      if (value['game'] == NumberSequenceDeck.gameId) {
        numbers.add(NumberSequenceSession.decode(value));
        continue;
      }
      if (value['game'] == OddOneOutDeck.gameId) {
        oddTiles.add(OddOneOutSession.decode(value));
        continue;
      }
      if (value['game'] == SudokuPuzzle.gameId) {
        sudokus.add(SudokuSession.decode(value));
        continue;
      }
      if (value['game'] == FocusTargetDeck.gameId) {
        focusTargets.add(FocusTargetSession.decode(value));
        continue;
      }
      if (value['game'] == VisualSearchDeck.gameId) {
        searches.add(VisualSearchSession.decode(value));
        continue;
      }
      if (value['game'] == SubtractionDeck.gameId) {
        subtractions.add(SubtractionSession.decode(value));
        continue;
      }
      if (value['game'] == MultiplicationDeck.gameId) {
        products.add(MultiplicationSession.decode(value));
        continue;
      }
      if (value['game'] == CubeCountingDeck.gameId) {
        cubes.add(CubeCountingSession.decode(value));
        continue;
      }
      if (value['game'] == QuickMatchDeck.gameId) {
        quickMatches.add(QuickMatchSession.decode(value));
        continue;
      }
      if (value['game'] == HanoiPuzzle.gameId) {
        hanoi.add(HanoiSession.decode(value));
        continue;
      }
      if (value['game'] == ShapeSequenceDeck.gameId) {
        shapes.add(ShapeSequenceSession.decode(value));
        continue;
      }
      if (value['game'] == SwitchingDeck.gameId) {
        switches.add(TaskSwitchingSession.decode(value));
        continue;
      }
      if (value['game'] == AnagramDeck.gameId) {
        anagrams.add(AnagramSession.decode(value));
        continue;
      }
      if (value['game'] == ObjectRecallDeck.gameId) {
        recallObjects.add(ObjectRecallSession.decode(value));
        continue;
      }
      if (value['game'] == NumberRecallDeck.gameId) {
        recalledNumbers.add(NumberRecallSession.decode(value));
        continue;
      }
      if (value['game'] == ColorRecallDeck.gameId) {
        recalledColors.add(ColorRecallSession.decode(value));
        continue;
      }
      if (value['game'] == FaceNameDeck.gameId) {
        faceNames.add(FaceNameSession.decode(value));
        continue;
      }
      if (value['game'] == SoundMemoryDeck.gameId) {
        soundMemories.add(SoundMemorySession.decode(value));
        continue;
      }
      if (value['game'] == MemoryPathDeck.gameId) {
        memoryPaths.add(MemoryPathSession.decode(value));
        continue;
      }
      if (value['game'] == HiddenObjectsDeck.gameId) {
        hiddenObjects.add(HiddenObjectsSession.decode(value));
        continue;
      }
      if (value['game'] == FlashMemoryDeck.gameId) {
        flashMemories.add(FlashMemorySession.decode(value));
        continue;
      }
      if (value['game'] == ReverseSequenceDeck.gameId) {
        reverseSequences.add(ReverseSequenceSession.decode(value));
        continue;
      }
      if (value['game'] == SymbolRecallDeck.gameId) {
        symbolRecalls.add(SymbolRecallSession.decode(value));
        continue;
      }
      if (value['game'] == StoryRecallDeck.gameId) {
        storyRecalls.add(StoryRecallSession.decode(value));
        continue;
      }
      if (value['game'] == WordRecallDeck.gameId) {
        wordRecalls.add(WordRecallSession.decode(value));
        continue;
      }
      if (value['game'] == DualMemoryDeck.gameId) {
        dualMemorySessions.add(DualMemorySession.decode(value));
        continue;
      }
      if (value['game'] == VisualSnapshotDeck.gameId) {
        visualSnapshots.add(VisualSnapshotSession.decode(value));
        continue;
      }
      if (value['game'] == LocationRecallDeck.gameId) {
        locationRecalls.add(LocationRecallSession.decode(value));
        continue;
      }
      if (value['game'] == MemoryMatrixDeck.gameId) {
        memoryMatrices.add(MemoryMatrixSession.decode(value));
        continue;
      }
      if (value['game'] == NBackDeck.gameId) {
        nBackSessions.add(NBackSession.decode(value));
        continue;
      }
      if (value['game'] == SymbolSequenceDeck.gameId) {
        symbolSequenceSessions.add(SymbolSequenceSession.decode(value));
        continue;
      }
      if (value['game'] == TruthLiesDeck.gameId) {
        truthLiesSessions.add(TruthLiesSession.decode(value));
        continue;
      }
      if (value['game'] == ConstraintPuzzleDeck.gameId) {
        constraintPuzzleSessions.add(ConstraintPuzzleSession.decode(value));
        continue;
      }
      if (value['game'] == CodeBreakerDeck.gameId) {
        codeBreakerSessions.add(CodeBreakerSession.decode(value));
        continue;
      }
      if (value['game'] == BalanceLogicDeck.gameId) {
        balanceLogicSessions.add(BalanceLogicSession.decode(value));
        continue;
      }
      if (value['game'] == OrderPuzzleDeck.gameId) {
        orderPuzzleSessions.add(OrderPuzzleSession.decode(value));
        continue;
      }
      if (value['game'] == DeductionCardsDeck.gameId) {
        deductionCardsSessions.add(DeductionCardsSession.decode(value));
        continue;
      }
      if (value['game'] == BooleanChallengeDeck.gameId) {
        booleanChallengeSessions.add(BooleanChallengeSession.decode(value));
        continue;
      }
      if (value['game'] == LogicGatesDeck.gameId) {
        logicGatesSessions.add(LogicGatesSession.decode(value));
        continue;
      }
      if (value['game'] == SetTheoryDeck.gameId) {
        setTheorySessions.add(SetTheorySession.decode(value));
        continue;
      }
      if (value['game'] == ShapeDeductionDeck.gameId) {
        shapeDeductionSessions.add(ShapeDeductionSession.decode(value));
        continue;
      }
      if (value['game'] == RiverCrossingDeck.gameId) {
        riverCrossingSessions.add(RiverCrossingSession.decode(value));
        continue;
      }
      if (value['game'] == KnightsTourDeck.gameId) {
        knightsTourSessions.add(KnightsTourSession.decode(value));
        continue;
      }
      if (value['game'] == DominoLogicDeck.gameId) {
        dominoLogicSessions.add(DominoLogicSession.decode(value));
        continue;
      }
      if (value['game'] == RuleDiscoveryDeck.gameId) {
        ruleDiscoverySessions.add(RuleDiscoverySession.decode(value));
        continue;
      }
      if (value['game'] == DetectiveLogicDeck.gameId) {
        detectiveLogicSessions.add(DetectiveLogicSession.decode(value));
        continue;
      }
      if (value['game'] == MovingTargetDeck.gameId) {
        movingTargetSessions.add(MovingTargetSession.decode(value));
        continue;
      }
      if (value['game'] == DifferenceHuntDeck.gameId) {
        differenceHuntSessions.add(DifferenceHuntSession.decode(value));
        continue;
      }
      if (value['game'] == SymbolScannerDeck.gameId) {
        symbolScannerSessions.add(SymbolScannerSession.decode(value));
        continue;
      }
      if (value['game'] == FocusShiftDeck.gameId) {
        focusShiftSessions.add(FocusShiftSession.decode(value));
        continue;
      }
      if (value['game'] == TargetCountingDeck.gameId) {
        targetCountingSessions.add(TargetCountingSession.decode(value));
        continue;
      }
      if (value['game'] == IgnoreNoiseDeck.gameId) {
        ignoreNoiseSessions.add(IgnoreNoiseSession.decode(value));
        continue;
      }
      if (value['game'] == SelectiveAttentionDeck.gameId) {
        selectiveAttentionSessions.add(SelectiveAttentionSession.decode(value));
        continue;
      }
      if (value['game'] == SignalWatchDeck.gameId) {
        signalWatchSessions.add(SignalWatchSession.decode(value));
        continue;
      }
      if (value['game'] == TrailConnectDeck.gameId) {
        trailConnectSessions.add(TrailConnectSession.decode(value));
        continue;
      }
      if (value['game'] == PeripheralFocusDeck.gameId) {
        peripheralFocusSessions.add(PeripheralFocusSession.decode(value));
        continue;
      }
      if (value['game'] == VisualFilterDeck.gameId) {
        visualFilterSessions.add(VisualFilterSession.decode(value));
        continue;
      }
      if (value['game'] == AttentionSwitchDeck.gameId) {
        attentionSwitchSessions.add(AttentionSwitchSession.decode(value));
        continue;
      }
      if (value['game'] == DivisionMasterDeck.gameId) {
        divisionMasterSessions.add(DivisionMasterSession.decode(value));
        continue;
      }
      if (value['game'] == NumberBalanceDeck.gameId) {
        numberBalanceSessions.add(NumberBalanceSession.decode(value));
        continue;
      }
      if (value['game'] == EquationBuilderDeck.gameId) {
        equationBuilderSessions.add(EquationBuilderSession.decode(value));
        continue;
      }
      if (value['game'] == MissingNumberDeck.gameId) {
        missingNumberSessions.add(MissingNumberSession.decode(value));
        continue;
      }
      if (value['game'] == MathSprintDeck.gameId) {
        mathSprintSessions.add(MathSprintSession.decode(value));
        continue;
      }
      if (value['game'] == FractionMatchDeck.gameId) {
        fractionMatchSessions.add(FractionMatchSession.decode(value));
        continue;
      }
      if (value['game'] == PercentageChallengeDeck.gameId) {
        percentageChallengeSessions.add(
          PercentageChallengeSession.decode(value),
        );
        continue;
      }
      if (value['game'] == EstimationDeck.gameId) {
        estimationSessions.add(EstimationSession.decode(value));
        continue;
      }
      if (value['game'] == NumberTowerDeck.gameId) {
        numberTowerSessions.add(NumberTowerSession.decode(value));
        continue;
      }
      if (value['game'] == MentalArithmeticDeck.gameId) {
        mentalArithmeticSessions.add(MentalArithmeticSession.decode(value));
        continue;
      }
      if (value['game'] == NumberSortingDeck.gameId) {
        numberSortingSessions.add(NumberSortingSession.decode(value));
        continue;
      }
      if (value['game'] == TargetNumberDeck.gameId) {
        targetNumberSessions.add(TargetNumberSession.decode(value));
        continue;
      }
      if (value['game'] == PrimeHunterDeck.gameId) {
        primeHunterSessions.add(PrimeHunterSession.decode(value));
        continue;
      }
      if (value['game'] == MathMatrixDeck.gameId) {
        mathMatrixSessions.add(MathMatrixSession.decode(value));
        continue;
      }
      if (value['game'] == RatioPuzzleDeck.gameId) {
        ratioPuzzleSessions.add(RatioPuzzleSession.decode(value));
        continue;
      }
      if (value['game'] == ArithmeticPathDeck.gameId) {
        arithmeticPathSessions.add(ArithmeticPathSession.decode(value));
        continue;
      }
      if (value['game'] == FinancialMathDeck.gameId) {
        financialMathSessions.add(FinancialMathSession.decode(value));
        continue;
      }
      if (value['game'] == MirrorImageDeck.gameId) {
        mirrorImageSessions.add(MirrorImageSession.decode(value));
        continue;
      }
      if (value['game'] == PaperFoldingDeck.gameId) {
        paperFoldingSessions.add(PaperFoldingSession.decode(value));
        continue;
      }
      if (value['game'] == TangramDeck.gameId) {
        tangramSessions.add(TangramSession.decode(value));
        continue;
      }
      if (value['game'] == ShapeAssemblyDeck.gameId) {
        shapeAssemblySessions.add(ShapeAssemblySession.decode(value));
        continue;
      }
      if (value['game'] == PerspectiveMatchDeck.gameId) {
        perspectiveMatchSessions.add(PerspectiveMatchSession.decode(value));
        continue;
      }
      if (value['game'] == ThreeDRotationDeck.gameId) {
        threeDRotationSessions.add(ThreeDRotationSession.decode(value));
        continue;
      }
      if (value['game'] == ShadowMatchDeck.gameId) {
        shadowMatchSessions.add(ShadowMatchSession.decode(value));
        continue;
      }
      if (value['game'] == BlockConstructionDeck.gameId) {
        blockConstructionSessions.add(BlockConstructionSession.decode(value));
        continue;
      }
      if (value['game'] == MazeNavigationDeck.gameId) {
        mazeNavigationSessions.add(MazeNavigationSession.decode(value));
        continue;
      }
      if (value['game'] == ObjectOrientationDeck.gameId) {
        objectOrientationSessions.add(ObjectOrientationSession.decode(value));
        continue;
      }
      if (value['game'] == SpatialGridDeck.gameId) {
        spatialGridSessions.add(SpatialGridSession.decode(value));
        continue;
      }
      if (value['game'] == ShapeTransformationDeck.gameId) {
        shapeTransformationSessions.add(
          ShapeTransformationSession.decode(value),
        );
        continue;
      }
      if (value['game'] == IsometricBuilderDeck.gameId) {
        isometricBuilderSessions.add(IsometricBuilderSession.decode(value));
        continue;
      }
      if (value['game'] == ColorRushDeck.gameId) {
        colorRushSessions.add(ColorRushSession.decode(value));
        continue;
      }
      if (value['game'] == RapidSortingDeck.gameId) {
        rapidSortingSessions.add(RapidSortingSession.decode(value));
        continue;
      }
      if (value['game'] == SymbolSprintDeck.gameId) {
        symbolSprintSessions.add(SymbolSprintSession.decode(value));
        continue;
      }
      if (value['game'] == FlashCompareDeck.gameId) {
        flashCompareSessions.add(FlashCompareSession.decode(value));
        continue;
      }
      if (value['game'] == SpeedDecisionDeck.gameId) {
        speedDecisionSessions.add(SpeedDecisionSession.decode(value));
        continue;
      }
      if (value['game'] == NumberRushDeck.gameId) {
        numberRushSessions.add(NumberRushSession.decode(value));
        continue;
      }
      if (value['game'] == DirectionRushDeck.gameId) {
        directionRushSessions.add(DirectionRushSession.decode(value));
        continue;
      }
      if (value['game'] == ReflexSwitchDeck.gameId) {
        reflexSwitchSessions.add(ReflexSwitchSession.decode(value));
        continue;
      }
      if (value['game'] == ColorPatternDeck.gameId) {
        colorPatternSessions.add(ColorPatternSession.decode(value));
        continue;
      }
      if (value['game'] == RhythmPatternDeck.gameId) {
        rhythmPatternSessions.add(RhythmPatternSession.decode(value));
        continue;
      }
      if (value['game'] == SymmetryDeck.gameId) {
        symmetrySessions.add(SymmetrySession.decode(value));
        continue;
      }
      if (value['game'] == PatternCompletionDeck.gameId) {
        patternCompletionSessions.add(PatternCompletionSession.decode(value));
        continue;
      }
      if (value['game'] == MosaicMatchDeck.gameId) {
        mosaicMatchSessions.add(MosaicMatchSession.decode(value));
        continue;
      }
      if (value['game'] == FractalPatternDeck.gameId) {
        fractalPatternSessions.add(FractalPatternSession.decode(value));
        continue;
      }
      if (value['game'] == TilePatternDeck.gameId) {
        tilePatternSessions.add(TilePatternSession.decode(value));
        continue;
      }
      if (value['game'] == VisualAnalogyDeck.gameId) {
        visualAnalogySessions.add(VisualAnalogySession.decode(value));
        continue;
      }
      if (value['game'] == GridTransformationDeck.gameId) {
        gridTransformationSessions.add(GridTransformationSession.decode(value));
        continue;
      }
      if (value['game'] == HiddenRuleDeck.gameId) {
        hiddenRuleSessions.add(HiddenRuleSession.decode(value));
        continue;
      }
      if (value['game'] == PatternSortingDeck.gameId) {
        patternSortingSessions.add(PatternSortingSession.decode(value));
        continue;
      }
      if (value['game'] == SequenceEvolutionDeck.gameId) {
        sequenceEvolutionSessions.add(SequenceEvolutionSession.decode(value));
        continue;
      }
      if (value['game'] == MultiAttributeDeck.gameId) {
        multiAttributeSessions.add(MultiAttributeSession.decode(value));
        continue;
      }
      if (value['game'] == PipeConnectDeck.gameId) {
        pipeConnectSessions.add(PipeConnectSession.decode(value));
        continue;
      }
      if (value['game'] == FlowNetworkDeck.gameId) {
        flowNetworkSessions.add(FlowNetworkSession.decode(value));
        continue;
      }
      if (value['game'] == SokobanDeck.gameId) {
        sokobanSessions.add(SokobanSession.decode(value));
        continue;
      }
      if (value['game'] == UnblockDeck.gameId) {
        unblockSessions.add(UnblockSession.decode(value));
        continue;
      }
      if (value['game'] == ResourcePlannerDeck.gameId) {
        resourcePlannerSessions.add(ResourcePlannerSession.decode(value));
        continue;
      }
      if (value['game'] == RouteOptimizerDeck.gameId) {
        routeOptimizerSessions.add(RouteOptimizerSession.decode(value));
        continue;
      }
      if (value['game'] == BridgeBuilderDeck.gameId) {
        bridgeBuilderSessions.add(BridgeBuilderSession.decode(value));
        continue;
      }
      if (value['game'] == CircuitPuzzleDeck.gameId) {
        circuitPuzzleSessions.add(CircuitPuzzleSession.decode(value));
        continue;
      }
      if (value['game'] == SlidingPuzzleDeck.gameId) {
        slidingPuzzleSessions.add(SlidingPuzzleSession.decode(value));
        continue;
      }
      if (value['game'] == TrafficControlDeck.gameId) {
        trafficControlSessions.add(TrafficControlSession.decode(value));
        continue;
      }
      if (value['game'] == GearPuzzleDeck.gameId) {
        gearPuzzleSessions.add(GearPuzzleSession.decode(value));
        continue;
      }
      if (value['game'] == ChainReactionDeck.gameId) {
        chainReactionSessions.add(ChainReactionSession.decode(value));
        continue;
      }
      if (value['game'] == LimitedMovesDeck.gameId) {
        limitedMovesSessions.add(LimitedMovesSession.decode(value));
        continue;
      }
      if (value['game'] == SplitAttentionDeck.gameId) {
        splitAttentionSessions.add(SplitAttentionSession.decode(value));
        continue;
      }
      if (value['game'] == AirTrafficDeck.gameId) {
        airTrafficSessions.add(AirTrafficSession.decode(value));
        continue;
      }
      if (value['game'] == TrainDispatcherDeck.gameId) {
        trainDispatcherSessions.add(TrainDispatcherSession.decode(value));
        continue;
      }
      if (value['game'] == KitchenManagerDeck.gameId) {
        kitchenManagerSessions.add(KitchenManagerSession.decode(value));
        continue;
      }
      if (value['game'] == DualArithmeticDeck.gameId) {
        dualArithmeticSessions.add(DualArithmeticSession.decode(value));
        continue;
      }
      if (value['game'] == SignalManagerDeck.gameId) {
        signalManagerSessions.add(SignalManagerSession.decode(value));
        continue;
      }
      if (value['game'] == MemoryReactionDeck.gameId) {
        memoryReactionSessions.add(MemoryReactionSession.decode(value));
        continue;
      }
      if (value['game'] == ControlCenterDeck.gameId) {
        controlCenterSessions.add(ControlCenterSession.decode(value));
        continue;
      }
      if (value['game'] == SynonymMatchDeck.gameId) {
        synonymMatchSessions.add(SynonymMatchSession.decode(value));
        continue;
      }
      if (value['game'] == AntonymMatchDeck.gameId) {
        antonymMatchSessions.add(AntonymMatchSession.decode(value));
        continue;
      }
      if (value['game'] == WordAssociationDeck.gameId) {
        wordAssociationSessions.add(WordAssociationSession.decode(value));
        continue;
      }
      if (value['game'] == SentenceOrderDeck.gameId) {
        sentenceOrderSessions.add(SentenceOrderSession.decode(value));
        continue;
      }
      if (value['game'] == MissingWordDeck.gameId) {
        missingWordSessions.add(MissingWordSession.decode(value));
        continue;
      }
      if (value['game'] == ReadingSprintDeck.gameId) {
        readingSprintSessions.add(ReadingSprintSession.decode(value));
        continue;
      }
      if (value['game'] == ReadingComprehensionDeck.gameId) {
        readingComprehensionSessions.add(
          ReadingComprehensionSession.decode(value),
        );
        continue;
      }
      if (value['game'] == VocabularyRecallDeck.gameId) {
        vocabularyRecallSessions.add(VocabularyRecallSession.decode(value));
        continue;
      }
      if (value['game'] == SpellingChallengeDeck.gameId) {
        spellingChallengeSessions.add(SpellingChallengeSession.decode(value));
        continue;
      }
      if (value['game'] == GrammarFixDeck.gameId) {
        grammarFixSessions.add(GrammarFixSession.decode(value));
        continue;
      }
      if (value['game'] == WordCategoriesDeck.gameId) {
        wordCategoriesSessions.add(WordCategoriesSession.decode(value));
        continue;
      }
      if (value['game'] == VerbalAnalogyDeck.gameId) {
        verbalAnalogySessions.add(VerbalAnalogySession.decode(value));
        continue;
      }
      if (value['game'] == ContextCluesDeck.gameId) {
        contextCluesSessions.add(ContextCluesSession.decode(value));
        continue;
      }
      if (value['game'] == WordGridDeck.gameId) {
        wordGridSessions.add(WordGridSession.decode(value));
        continue;
      }
      if (value['game'] == WordGuessDeck.gameId) {
        wordGuessSessions.add(WordGuessSession.decode(value));
        continue;
      }
      if (value['game'] == FourGroupsDeck.gameId) {
        fourGroupsSessions.add(FourGroupsSession.decode(value));
        continue;
      }
      if (value['game'] == BrevityDeck.gameId) {
        brevitySessions.add(BrevitySession.decode(value));
        continue;
      }
      if (value['game'] == WordLadderDeck.gameId) {
        wordLadderSessions.add(WordLadderSession.decode(value));
        continue;
      }
      if (value['game'] == LetterHiveDeck.gameId) {
        letterHiveSessions.add(LetterHiveSession.decode(value));
        continue;
      }
      if (value['game'] == MiniCrosswordDeck.gameId) {
        miniCrosswordSessions.add(MiniCrosswordSession.decode(value));
        continue;
      }
      if (value['game'] == ThemeSearchDeck.gameId) {
        themeSearchSessions.add(ThemeSearchSession.decode(value));
        continue;
      }
      if (value['game'] == NonogramDeck.gameId) {
        nonogramSessions.add(NonogramSession.decode(value));
        continue;
      }
      if (value['game'] == LogicMinesDeck.gameId) {
        logicMinesSessions.add(LogicMinesSession.decode(value));
        continue;
      }
      if (value['game'] == TakuzuDeck.gameId) {
        takuzuSessions.add(TakuzuSession.decode(value));
        continue;
      }
      if (value['game'] == FutoshikiDeck.gameId) {
        futoshikiSessions.add(FutoshikiSession.decode(value));
        continue;
      }
      if (value['game'] == SkyscrapersDeck.gameId) {
        skyscrapersSessions.add(SkyscrapersSession.decode(value));
        continue;
      }
      if (value['game'] == AkariDeck.gameId) {
        akariSessions.add(AkariSession.decode(value));
        continue;
      }
      if (value['game'] == KenKenDeck.gameId) {
        kenKenSessions.add(KenKenSession.decode(value));
        continue;
      }
      if (value['game'] == StarBattleDeck.gameId) {
        starBattleSessions.add(StarBattleSession.decode(value));
        continue;
      }
      if (value['game'] == MateInOneDeck.gameId) {
        mateInOneSessions.add(MateInOneSession.decode(value));
        continue;
      }
      if (value['game'] == LightsOutDeck.gameId) {
        lightsOutSessions.add(LightsOutSession.decode(value));
        continue;
      }
      if (value['game'] == TileMergeDeck.gameId) {
        tileMergeSessions.add(TileMergeSession.decode(value));
        continue;
      }
      if (value['game'] == DotEstimateDeck.gameId) {
        dotEstimateSessions.add(DotEstimateSession.decode(value));
        continue;
      }
      if (value['game'] == MoreOrLessDeck.gameId) {
        moreOrLessSessions.add(MoreOrLessSession.decode(value));
        continue;
      }
      if (value['game'] == MakeTargetDeck.gameId) {
        makeTargetSessions.add(MakeTargetSession.decode(value));
        continue;
      }
      if (value['game'] == PinballRecallDeck.gameId) {
        pinballRecallSessions.add(PinballRecallSession.decode(value));
        continue;
      }
      if (value['game'] == RiverWatchDeck.gameId) {
        riverWatchSessions.add(RiverWatchSession.decode(value));
        continue;
      }
      if (value['game'] == SpatialMatchDeck.gameId) {
        spatialMatchSessions.add(SpatialMatchSession.decode(value));
        continue;
      }
      if (value['game'] == NoRepeatDeck.gameId) {
        noRepeatSessions.add(NoRepeatSession.decode(value));
        continue;
      }
      if (value['game'] == DrumBeatDeck.gameId) {
        drumBeatSessions.add(DrumBeatSession.decode(value));
        continue;
      }
      if (value['game'] == TowerStackDeck.gameId) {
        towerStackSessions.add(TowerStackSession.decode(value));
        continue;
      }
      if (value['game'] == NumberLinkDeck.gameId) {
        numberLinkSessions.add(NumberLinkSession.decode(value));
        continue;
      }
      if (value['game'] == FlightPathDeck.gameId) {
        flightPathSessions.add(FlightPathSession.decode(value));
        continue;
      }
      final row = _record(value, {
        'game',
        'id',
        'seed',
        'tier',
        'selfPaced',
        'generatorVersion',
        'scoreVersion',
        'rounds',
        'completedMs',
        if (version >= memoryTimeVersion) 'activeMs',
      });
      final id = row['id'];
      final seed = row['seed'];
      final tier = row['tier'];
      final selfPaced = row['selfPaced'];
      final completedMs = row['completedMs'];
      if (row['game'] != MemorySession.gameId ||
          id is! String ||
          seed is! int ||
          tier is! String ||
          selfPaced is! bool ||
          (completedMs != null && completedMs is! int)) {
        throw const FormatException('Invalid backup session fields.');
      }
      memory.add((
        session: MemorySession.decode(
          id: id,
          seed: seed,
          tier: tier,
          selfPaced: selfPaced,
          generatorVersion: row['generatorVersion'],
          scoreVersion: row['scoreVersion'],
          rounds: row['rounds'],
          activeMs: row['activeMs'],
        ),
        completedMs: completedMs as int?,
      ));
    }
    if (version == memoryTimeVersion &&
        !memory.any((entry) => entry.session.activeMs != null)) {
      throw const FormatException('Missing measured session time.');
    }
    if (version == additionTimeVersion &&
        !addition.any((session) => session.activeMs != null)) {
      throw const FormatException('Missing measured Quick Addition time.');
    }
    if (version == logicTimeVersion &&
        !logic.any((session) => session.activeMs != null)) {
      throw const FormatException('Missing measured Logic Grid time.');
    }
    if (version == colorTimeVersion &&
        !color.any((session) => session.activeMs != null)) {
      throw const FormatException('Missing measured Color Conflict time.');
    }
    if (version == rotationTimeVersion &&
        !rotation.any((session) => session.activeMs != null)) {
      throw const FormatException('Missing Mental Rotation time scope.');
    }
    if (version == reactionTimeVersion &&
        !reaction.any((session) => session.activeMs != null)) {
      throw const FormatException('Missing Reaction Tap time scope.');
    }
    if (version == wordTimeVersion &&
        !words.any((session) => session.activeMs != null)) {
      throw const FormatException('Missing Word Builder time scope.');
    }
    if (version == waterTimeVersion &&
        !water.any((session) => session.activeMs != null)) {
      throw const FormatException('Missing Water Sort time scope.');
    }
    if (version == patternTimeVersion &&
        !patterns.any((session) => session.activeMs != null)) {
      throw const FormatException('Missing Pattern Matrix time scope.');
    }
    if (version == dualTimeVersion &&
        !dual.any((session) => session.activeMs != null)) {
      throw const FormatException('Missing Dual Task time scope.');
    }
    return ProgressBackup._(
      memory,
      games.contains(LogicPuzzle.gameId) ? logic : null,
      games.contains(ColorConflictDeck.gameId) ? color : null,
      games.contains(AdditionDeck.gameId) ? addition : null,
      games.contains(RotationPuzzle.gameId) ? rotation : null,
      games.contains(ReactionPlan.gameId) ? reaction : null,
      games.contains(WordBoard.gameId) ? words : null,
      games.contains(WaterPuzzle.gameId) ? water : null,
      games.contains(PatternPuzzle.gameId) ? patterns : null,
      games.contains(DualRun.gameId) ? dual : null,
      games.contains(SequenceDeck.gameId) ? sequences : null,
      games.contains(CardMatchDeck.gameId) ? cards : null,
      games.contains(NumberSequenceDeck.gameId) ? numbers : null,
      games.contains(OddOneOutDeck.gameId) ? oddTiles : null,
      games.contains(SudokuPuzzle.gameId) ? sudokus : null,
      games.contains(FocusTargetDeck.gameId) ? focusTargets : null,
      games.contains(VisualSearchDeck.gameId) ? searches : null,
      games.contains(SubtractionDeck.gameId) ? subtractions : null,
      games.contains(MultiplicationDeck.gameId) ? products : null,
      games.contains(CubeCountingDeck.gameId) ? cubes : null,
      games.contains(QuickMatchDeck.gameId) ? quickMatches : null,
      games.contains(HanoiPuzzle.gameId) ? hanoi : null,
      games.contains(ShapeSequenceDeck.gameId) ? shapes : null,
      games.contains(SwitchingDeck.gameId) ? switches : null,
      games.contains(AnagramDeck.gameId) ? anagrams : null,
      games.contains(ObjectRecallDeck.gameId) ? recallObjects : null,
      games.contains(NumberRecallDeck.gameId) ? recalledNumbers : null,
      games.contains(ColorRecallDeck.gameId) ? recalledColors : null,
      games.contains(FaceNameDeck.gameId) ? faceNames : null,
      games.contains(SoundMemoryDeck.gameId) ? soundMemories : null,
      games.contains(MemoryPathDeck.gameId) ? memoryPaths : null,
      games.contains(HiddenObjectsDeck.gameId) ? hiddenObjects : null,
      games.contains(FlashMemoryDeck.gameId) ? flashMemories : null,
      games.contains(ReverseSequenceDeck.gameId) ? reverseSequences : null,
      games.contains(SymbolRecallDeck.gameId) ? symbolRecalls : null,
      games.contains(StoryRecallDeck.gameId) ? storyRecalls : null,
      games.contains(WordRecallDeck.gameId) ? wordRecalls : null,
      games.contains(DualMemoryDeck.gameId) ? dualMemorySessions : null,
      games.contains(VisualSnapshotDeck.gameId) ? visualSnapshots : null,
      games.contains(LocationRecallDeck.gameId) ? locationRecalls : null,
      games.contains(MemoryMatrixDeck.gameId) ? memoryMatrices : null,
      games.contains(NBackDeck.gameId) ? nBackSessions : null,
      games.contains(SymbolSequenceDeck.gameId) ? symbolSequenceSessions : null,
      games.contains(TruthLiesDeck.gameId) ? truthLiesSessions : null,
      games.contains(ConstraintPuzzleDeck.gameId)
          ? constraintPuzzleSessions
          : null,
      games.contains(CodeBreakerDeck.gameId) ? codeBreakerSessions : null,
      games.contains(BalanceLogicDeck.gameId) ? balanceLogicSessions : null,
      games.contains(OrderPuzzleDeck.gameId) ? orderPuzzleSessions : null,
      games.contains(DeductionCardsDeck.gameId) ? deductionCardsSessions : null,
      games.contains(BooleanChallengeDeck.gameId)
          ? booleanChallengeSessions
          : null,
      games.contains(LogicGatesDeck.gameId) ? logicGatesSessions : null,
      games.contains(SetTheoryDeck.gameId) ? setTheorySessions : null,
      games.contains(ShapeDeductionDeck.gameId) ? shapeDeductionSessions : null,
      games.contains(RiverCrossingDeck.gameId) ? riverCrossingSessions : null,
      games.contains(KnightsTourDeck.gameId) ? knightsTourSessions : null,
      games.contains(DominoLogicDeck.gameId) ? dominoLogicSessions : null,
      games.contains(RuleDiscoveryDeck.gameId) ? ruleDiscoverySessions : null,
      games.contains(DetectiveLogicDeck.gameId) ? detectiveLogicSessions : null,
      games.contains(MovingTargetDeck.gameId) ? movingTargetSessions : null,
      games.contains(DifferenceHuntDeck.gameId) ? differenceHuntSessions : null,
      games.contains(SymbolScannerDeck.gameId) ? symbolScannerSessions : null,
      games.contains(FocusShiftDeck.gameId) ? focusShiftSessions : null,
      games.contains(TargetCountingDeck.gameId) ? targetCountingSessions : null,
      games.contains(IgnoreNoiseDeck.gameId) ? ignoreNoiseSessions : null,
      games.contains(SelectiveAttentionDeck.gameId)
          ? selectiveAttentionSessions
          : null,
      games.contains(SignalWatchDeck.gameId) ? signalWatchSessions : null,
      games.contains(TrailConnectDeck.gameId) ? trailConnectSessions : null,
      games.contains(PeripheralFocusDeck.gameId)
          ? peripheralFocusSessions
          : null,
      games.contains(VisualFilterDeck.gameId) ? visualFilterSessions : null,
      games.contains(AttentionSwitchDeck.gameId)
          ? attentionSwitchSessions
          : null,
      games.contains(DivisionMasterDeck.gameId) ? divisionMasterSessions : null,
      games.contains(NumberBalanceDeck.gameId) ? numberBalanceSessions : null,
      games.contains(EquationBuilderDeck.gameId)
          ? equationBuilderSessions
          : null,
      games.contains(MissingNumberDeck.gameId) ? missingNumberSessions : null,
      games.contains(MathSprintDeck.gameId) ? mathSprintSessions : null,
      games.contains(FractionMatchDeck.gameId) ? fractionMatchSessions : null,
      games.contains(PercentageChallengeDeck.gameId)
          ? percentageChallengeSessions
          : null,
      games.contains(EstimationDeck.gameId) ? estimationSessions : null,
      games.contains(NumberTowerDeck.gameId) ? numberTowerSessions : null,
      games.contains(MentalArithmeticDeck.gameId)
          ? mentalArithmeticSessions
          : null,
      games.contains(NumberSortingDeck.gameId) ? numberSortingSessions : null,
      games.contains(TargetNumberDeck.gameId) ? targetNumberSessions : null,
      games.contains(PrimeHunterDeck.gameId) ? primeHunterSessions : null,
      games.contains(MathMatrixDeck.gameId) ? mathMatrixSessions : null,
      games.contains(RatioPuzzleDeck.gameId) ? ratioPuzzleSessions : null,
      games.contains(ArithmeticPathDeck.gameId) ? arithmeticPathSessions : null,
      games.contains(FinancialMathDeck.gameId) ? financialMathSessions : null,
      games.contains(MirrorImageDeck.gameId) ? mirrorImageSessions : null,
      games.contains(PaperFoldingDeck.gameId) ? paperFoldingSessions : null,
      games.contains(TangramDeck.gameId) ? tangramSessions : null,
      games.contains(ShapeAssemblyDeck.gameId) ? shapeAssemblySessions : null,
      games.contains(PerspectiveMatchDeck.gameId)
          ? perspectiveMatchSessions
          : null,
      games.contains(ThreeDRotationDeck.gameId) ? threeDRotationSessions : null,
      games.contains(ShadowMatchDeck.gameId) ? shadowMatchSessions : null,
      games.contains(BlockConstructionDeck.gameId)
          ? blockConstructionSessions
          : null,
      games.contains(MazeNavigationDeck.gameId) ? mazeNavigationSessions : null,
      games.contains(ObjectOrientationDeck.gameId)
          ? objectOrientationSessions
          : null,
      games.contains(SpatialGridDeck.gameId) ? spatialGridSessions : null,
      games.contains(ShapeTransformationDeck.gameId)
          ? shapeTransformationSessions
          : null,
      games.contains(IsometricBuilderDeck.gameId)
          ? isometricBuilderSessions
          : null,
      games.contains(ColorRushDeck.gameId) ? colorRushSessions : null,
      games.contains(RapidSortingDeck.gameId) ? rapidSortingSessions : null,
      games.contains(SymbolSprintDeck.gameId) ? symbolSprintSessions : null,
      games.contains(FlashCompareDeck.gameId) ? flashCompareSessions : null,
      games.contains(SpeedDecisionDeck.gameId) ? speedDecisionSessions : null,
      games.contains(NumberRushDeck.gameId) ? numberRushSessions : null,
      games.contains(DirectionRushDeck.gameId) ? directionRushSessions : null,
      games.contains(ReflexSwitchDeck.gameId) ? reflexSwitchSessions : null,
      games.contains(ColorPatternDeck.gameId) ? colorPatternSessions : null,
      games.contains(RhythmPatternDeck.gameId) ? rhythmPatternSessions : null,
      games.contains(SymmetryDeck.gameId) ? symmetrySessions : null,
      games.contains(PatternCompletionDeck.gameId)
          ? patternCompletionSessions
          : null,
      games.contains(MosaicMatchDeck.gameId) ? mosaicMatchSessions : null,
      games.contains(FractalPatternDeck.gameId) ? fractalPatternSessions : null,
      games.contains(TilePatternDeck.gameId) ? tilePatternSessions : null,
      games.contains(VisualAnalogyDeck.gameId) ? visualAnalogySessions : null,
      games.contains(GridTransformationDeck.gameId)
          ? gridTransformationSessions
          : null,
      games.contains(HiddenRuleDeck.gameId) ? hiddenRuleSessions : null,
      games.contains(PatternSortingDeck.gameId) ? patternSortingSessions : null,
      games.contains(SequenceEvolutionDeck.gameId)
          ? sequenceEvolutionSessions
          : null,
      games.contains(MultiAttributeDeck.gameId) ? multiAttributeSessions : null,
      games.contains(PipeConnectDeck.gameId) ? pipeConnectSessions : null,
      games.contains(FlowNetworkDeck.gameId) ? flowNetworkSessions : null,
      games.contains(SokobanDeck.gameId) ? sokobanSessions : null,
      games.contains(UnblockDeck.gameId) ? unblockSessions : null,
      games.contains(ResourcePlannerDeck.gameId)
          ? resourcePlannerSessions
          : null,
      games.contains(RouteOptimizerDeck.gameId) ? routeOptimizerSessions : null,
      games.contains(BridgeBuilderDeck.gameId) ? bridgeBuilderSessions : null,
      games.contains(CircuitPuzzleDeck.gameId) ? circuitPuzzleSessions : null,
      games.contains(SlidingPuzzleDeck.gameId) ? slidingPuzzleSessions : null,
      games.contains(TrafficControlDeck.gameId) ? trafficControlSessions : null,
      games.contains(GearPuzzleDeck.gameId) ? gearPuzzleSessions : null,
      games.contains(ChainReactionDeck.gameId) ? chainReactionSessions : null,
      games.contains(LimitedMovesDeck.gameId) ? limitedMovesSessions : null,
      games.contains(SplitAttentionDeck.gameId) ? splitAttentionSessions : null,
      games.contains(AirTrafficDeck.gameId) ? airTrafficSessions : null,
      games.contains(TrainDispatcherDeck.gameId)
          ? trainDispatcherSessions
          : null,
      games.contains(KitchenManagerDeck.gameId) ? kitchenManagerSessions : null,
      games.contains(DualArithmeticDeck.gameId) ? dualArithmeticSessions : null,
      games.contains(SignalManagerDeck.gameId) ? signalManagerSessions : null,
      games.contains(MemoryReactionDeck.gameId) ? memoryReactionSessions : null,
      games.contains(ControlCenterDeck.gameId) ? controlCenterSessions : null,
      games.contains(SynonymMatchDeck.gameId) ? synonymMatchSessions : null,
      games.contains(AntonymMatchDeck.gameId) ? antonymMatchSessions : null,
      games.contains(WordAssociationDeck.gameId)
          ? wordAssociationSessions
          : null,
      games.contains(SentenceOrderDeck.gameId) ? sentenceOrderSessions : null,
      games.contains(MissingWordDeck.gameId) ? missingWordSessions : null,
      games.contains(ReadingSprintDeck.gameId) ? readingSprintSessions : null,
      games.contains(ReadingComprehensionDeck.gameId)
          ? readingComprehensionSessions
          : null,
      games.contains(VocabularyRecallDeck.gameId)
          ? vocabularyRecallSessions
          : null,
      games.contains(SpellingChallengeDeck.gameId)
          ? spellingChallengeSessions
          : null,
      games.contains(GrammarFixDeck.gameId) ? grammarFixSessions : null,
      games.contains(WordCategoriesDeck.gameId) ? wordCategoriesSessions : null,
      games.contains(VerbalAnalogyDeck.gameId) ? verbalAnalogySessions : null,
      games.contains(ContextCluesDeck.gameId) ? contextCluesSessions : null,
      games.contains(WordGridDeck.gameId) ? wordGridSessions : null,
      games.contains(WordGuessDeck.gameId) ? wordGuessSessions : null,
      games.contains(FourGroupsDeck.gameId) ? fourGroupsSessions : null,
      games.contains(BrevityDeck.gameId) ? brevitySessions : null,
      games.contains(WordLadderDeck.gameId) ? wordLadderSessions : null,
      games.contains(LetterHiveDeck.gameId) ? letterHiveSessions : null,
      games.contains(MiniCrosswordDeck.gameId) ? miniCrosswordSessions : null,
      games.contains(ThemeSearchDeck.gameId) ? themeSearchSessions : null,
      games.contains(NonogramDeck.gameId) ? nonogramSessions : null,
      games.contains(LogicMinesDeck.gameId) ? logicMinesSessions : null,
      games.contains(TakuzuDeck.gameId) ? takuzuSessions : null,
      games.contains(FutoshikiDeck.gameId) ? futoshikiSessions : null,
      games.contains(SkyscrapersDeck.gameId) ? skyscrapersSessions : null,
      games.contains(AkariDeck.gameId) ? akariSessions : null,
      games.contains(KenKenDeck.gameId) ? kenKenSessions : null,
      games.contains(StarBattleDeck.gameId) ? starBattleSessions : null,
      games.contains(MateInOneDeck.gameId) ? mateInOneSessions : null,
      games.contains(LightsOutDeck.gameId) ? lightsOutSessions : null,
      games.contains(TileMergeDeck.gameId) ? tileMergeSessions : null,
      games.contains(DotEstimateDeck.gameId) ? dotEstimateSessions : null,
      games.contains(MoreOrLessDeck.gameId) ? moreOrLessSessions : null,
      games.contains(MakeTargetDeck.gameId) ? makeTargetSessions : null,
      games.contains(PinballRecallDeck.gameId) ? pinballRecallSessions : null,
      games.contains(RiverWatchDeck.gameId) ? riverWatchSessions : null,
      games.contains(SpatialMatchDeck.gameId) ? spatialMatchSessions : null,
      games.contains(NoRepeatDeck.gameId) ? noRepeatSessions : null,
      games.contains(DrumBeatDeck.gameId) ? drumBeatSessions : null,
      games.contains(TowerStackDeck.gameId) ? towerStackSessions : null,
      games.contains(NumberLinkDeck.gameId) ? numberLinkSessions : null,
      games.contains(FlightPathDeck.gameId) ? flightPathSessions : null,
      scoped: scoped,
      garden: garden,
      progression: progression,
      additionAssessments: additionAssessments,
      appState: appState,
    );
  }

  static List<AdditionSession> _decodeAdditionAssessments(Object? value) {
    final scope = _record(value, const {'version', 'sessions'});
    final rows = scope['sessions'];
    if (scope['version'] != AdditionAssessment.version || rows is! List) {
      throw const FormatException('Unsupported assessment scope.');
    }
    if (rows.length > maxSessions) throw const BackupTooLarge();
    return [
      for (final row in rows)
        if (row is Map<String, dynamic>)
          AdditionAssessment.decode(row)
        else
          throw const FormatException('Unexpected assessment row.'),
    ];
  }

  static Map<String, dynamic> _record(Object? value, Set<String> keys) {
    if (value is! Map<String, dynamic> ||
        value.length != keys.length ||
        !value.keys.every(keys.contains)) {
      throw const FormatException('Unexpected backup fields.');
    }
    return value;
  }

  static Object? _decodeJson(String text) {
    // The scoped payload adds one level to the legacy sessions array.
    var depth = 0;
    var inString = false;
    var escaped = false;
    for (var index = 0; index < text.length; index++) {
      final code = text.codeUnitAt(index);
      if (inString) {
        if (escaped) {
          escaped = false;
        } else if (code == 92) {
          escaped = true;
        } else if (code == 34) {
          inString = false;
        }
      } else if (code == 34) {
        inString = true;
      } else if (code == 123 || code == 91) {
        if (++depth > 5) {
          throw const FormatException('Backup nesting exceeds limit.');
        }
      } else if (code == 125 || code == 93) {
        if (--depth < 0) {
          throw const FormatException('Invalid backup structure.');
        }
      }
    }
    return jsonDecode(text);
  }
}

/// A progress backup split across several files when it is too large for
/// one. Each part stays within [ProgressBackup.maxBytes] and
/// [ProgressBackup.maxSessions]. The parts carry the checksum of the whole
/// payload, and decoding reassembles them and verifies that checksum before
/// anything is restored, so a restore is all or nothing.
final class ProgressBackupSet {
  ProgressBackupSet._();

  static const format = 'cognivia-progress-part';
  static const maxParts = 20;

  static String fileName(int index, int count) =>
      'brainvolve-progress-part-${index + 1}-of-$count.json';

  /// The position and size of a part file, or null for any other file.
  static ({int index, int count, String set})? peek(Uint8List bytes) {
    if (bytes.length > ProgressBackup.maxBytes) return null;
    try {
      final value = jsonDecode(utf8.decode(bytes));
      if (value is Map<String, dynamic> &&
          value['format'] == format &&
          value['index'] is int &&
          value['count'] is int &&
          value['set'] is String) {
        return (
          index: value['index'] as int,
          count: value['count'] as int,
          set: value['set'] as String,
        );
      }
    } on FormatException {
      return null;
    }
    return null;
  }

  static List<Uint8List> encode(ProgressBackup backup) {
    final payload = backup._payload();
    final full = jsonDecode(payload);
    if (full is! Map<String, dynamic> || full['sessions'] is! List) {
      throw StateError('Only scoped backups can be split.');
    }
    final setId = sha256.convert(utf8.encode(payload)).toString();
    final progression = full['progression'];
    final rewards =
        progression is Map<String, dynamic> && progression['rewards'] is List
        ? progression['rewards'] as List
        : const [];
    // Sessions and training rewards are the only lists that grow with play,
    // so both are spread over the parts. The payload is stored as an
    // escaped string, so each part budgets half a file.
    const budget = ProgressBackup.maxBytes ~/ 2;
    final chunks = <({List<Object?> sessions, List<Object?> rewards})>[];
    var current = (sessions: <Object?>[], rewards: <Object?>[]);
    var size = 0;
    void add(Object? row, bool reward) {
      final length = utf8.encode(jsonEncode(row)).length + 1;
      final rows = current.sessions.length + current.rewards.length;
      if (rows > 0 &&
          (size + length > budget ||
              current.sessions.length >= ProgressBackup.maxSessions ||
              current.rewards.length >=
                  ProgressionBackup.maxSingleFileRecords)) {
        chunks.add(current);
        current = (sessions: <Object?>[], rewards: <Object?>[]);
        size = 0;
      }
      (reward ? current.rewards : current.sessions).add(row);
      size += length;
    }

    for (final row in full['sessions'] as List) {
      add(row, false);
    }
    for (final row in rewards) {
      add(row, true);
    }
    chunks.add(current);
    if (chunks.length > maxParts) throw const BackupTooLarge();
    return [
      for (final (index, chunk) in chunks.indexed)
        () {
          final part = jsonEncode(
            index == 0
                ? {
                    for (final MapEntry(:key, :value) in full.entries)
                      key: switch (key) {
                        'sessions' => chunk.sessions,
                        'progression' => {
                          for (final MapEntry(:key, :value)
                              in (value as Map<String, dynamic>).entries)
                            key: key == 'rewards' ? chunk.rewards : value,
                        },
                        _ => value,
                      },
                  }
                : {'sessions': chunk.sessions, 'rewards': chunk.rewards},
          );
          final bytes = utf8.encode(
            jsonEncode({
              'format': format,
              'version': backup.version,
              'set': setId,
              'index': index,
              'count': chunks.length,
              'sha256': sha256.convert(utf8.encode(part)).toString(),
              'payload': part,
            }),
          );
          if (bytes.length > ProgressBackup.maxBytes) {
            throw const BackupTooLarge();
          }
          return bytes;
        }(),
    ];
  }

  /// Reassembles parts given in any order and verifies the whole set before
  /// returning one backup to restore in a single transaction.
  static ProgressBackup decode(List<Uint8List> files, {bool lenient = false}) {
    if (files.isEmpty || files.length > maxParts) {
      throw const FormatException('Unexpected number of backup parts.');
    }
    final parts = <int, Map<String, dynamic>>{};
    String? setId;
    int? version, count;
    for (final bytes in files) {
      if (bytes.length > ProgressBackup.maxBytes) throw const BackupTooLarge();
      final envelope = ProgressBackup._record(
        ProgressBackup._decodeJson(utf8.decode(bytes)),
        const {
          'format',
          'version',
          'set',
          'index',
          'count',
          'sha256',
          'payload',
        },
      );
      final payload = envelope['payload'];
      final index = envelope['index'];
      if (envelope['format'] != format ||
          payload is! String ||
          index is! int ||
          envelope['count'] is! int ||
          envelope['version'] is! int ||
          envelope['set'] is! String) {
        throw const FormatException('Unsupported backup part.');
      }
      if (sha256.convert(utf8.encode(payload)).toString() !=
          envelope['sha256']) {
        throw const FormatException('Backup checksum mismatch.');
      }
      setId ??= envelope['set'] as String;
      version ??= envelope['version'] as int;
      count ??= envelope['count'] as int;
      if (envelope['set'] != setId ||
          envelope['version'] != version ||
          envelope['count'] != count ||
          index < 0 ||
          index >= count ||
          parts.containsKey(index)) {
        throw const FormatException('Backup parts do not belong together.');
      }
      final decoded = ProgressBackup._decodeJson(payload);
      if (decoded is! Map<String, dynamic> || decoded['sessions'] is! List) {
        throw const FormatException('Invalid backup part.');
      }
      if (index > 0 && decoded['rewards'] is! List) {
        throw const FormatException('Invalid backup part.');
      }
      parts[index] = decoded;
    }
    if (parts.length != count) {
      throw const FormatException('Backup parts are missing.');
    }
    if (version! < ProgressBackup.scopedVersion ||
        version > ProgressBackup.supportedVersion) {
      throw const FormatException('Unsupported backup format.');
    }
    final ordered = [for (var i = 0; i < count!; i++) parts[i]!];
    final first = ordered.first;
    List<Object?> joined(String key, List<Object?> head) => [
      ...head,
      for (final part in ordered.skip(1)) ...(part[key] as List),
    ];
    final payload = jsonEncode({
      for (final MapEntry(:key, :value) in first.entries)
        key: switch (key) {
          'sessions' => joined('sessions', value as List),
          'progression' when value is Map<String, dynamic> => {
            for (final MapEntry(:key, :value) in value.entries)
              key: key == 'rewards' && value is List
                  ? joined('rewards', value)
                  : value,
          },
          _ => value,
        },
    });
    if (sha256.convert(utf8.encode(payload)).toString() != setId) {
      throw const FormatException('Backup set checksum mismatch.');
    }
    return ProgressBackup._fromPayload(
      version,
      payload,
      ProgressBackup.maxSetSessions,
      lenient: lenient,
    );
  }
}
