import 'package:flutter/widgets.dart';

import '../games/framework/expansion_game_store.dart';
import '../games/framework/game_definition.dart';
import '../games/framework/puzzle_levels.dart';
import '../games/attention/attention_switch_screen.dart';
import '../games/attention/difference_hunt_screen.dart';
import '../games/attention/focus_shift_screen.dart';
import '../games/attention/ignore_noise_screen.dart';
import '../games/attention/moving_target_screen.dart';
import '../games/attention/peripheral_focus_screen.dart';
import '../games/attention/selective_attention_screen.dart';
import '../games/attention/signal_watch_screen.dart';
import '../games/attention/symbol_scanner_screen.dart';
import '../games/attention/target_counting_screen.dart';
import '../games/attention/trail_connect_screen.dart';
import '../games/attention/visual_filter_screen.dart';
import '../games/language/antonym_match_screen.dart';
import '../games/language/context_clues_screen.dart';
import '../games/language/grammar_fix_screen.dart';
import '../games/language/missing_word_screen.dart';
import '../games/language/reading_comprehension_screen.dart';
import '../games/language/reading_sprint_screen.dart';
import '../games/language/sentence_order_screen.dart';
import '../games/language/spelling_challenge_screen.dart';
import '../games/language/synonym_match_screen.dart';
import '../games/language/verbal_analogy_screen.dart';
import '../games/language/vocabulary_recall_screen.dart';
import '../games/language/word_association_screen.dart';
import '../games/language/word_categories_screen.dart';
import '../games/logic/balance_logic_screen.dart';
import '../games/logic/boolean_challenge_screen.dart';
import '../games/logic/code_breaker_screen.dart';
import '../games/logic/constraint_puzzle_screen.dart';
import '../games/logic/deduction_cards_screen.dart';
import '../games/logic/detective_logic_screen.dart';
import '../games/logic/domino_logic_screen.dart';
import '../games/logic/knights_tour_screen.dart';
import '../games/logic/logic_gates_screen.dart';
import '../games/logic/order_puzzle_screen.dart';
import '../games/logic/river_crossing_screen.dart';
import '../games/logic/rule_discovery_screen.dart';
import '../games/logic/set_theory_screen.dart';
import '../games/logic/shape_deduction_screen.dart';
import '../games/logic/symbol_sequence_screen.dart';
import '../games/logic/truth_lies_screen.dart';
import '../games/math/arithmetic_path_screen.dart';
import '../games/math/division_master_screen.dart';
import '../games/math/equation_builder_screen.dart';
import '../games/math/estimation_screen.dart';
import '../games/math/financial_math_screen.dart';
import '../games/math/fraction_match_screen.dart';
import '../games/math/math_matrix_screen.dart';
import '../games/math/math_sprint_screen.dart';
import '../games/math/mental_arithmetic_screen.dart';
import '../games/math/missing_number_screen.dart';
import '../games/math/number_balance_screen.dart';
import '../games/math/number_sorting_screen.dart';
import '../games/math/number_tower_screen.dart';
import '../games/math/percentage_challenge_screen.dart';
import '../games/math/prime_hunter_screen.dart';
import '../games/math/ratio_puzzle_screen.dart';
import '../games/math/target_number_screen.dart';
import '../games/memory/color_recall_screen.dart';
import '../games/memory/dual_memory_screen.dart';
import '../games/memory/face_name_screen.dart';
import '../games/memory/flash_memory_screen.dart';
import '../games/memory/hidden_objects_screen.dart';
import '../games/memory/location_recall_screen.dart';
import '../games/memory/memory_matrix_screen.dart';
import '../games/memory/memory_path_screen.dart';
import '../games/memory/n_back_screen.dart';
import '../games/memory/number_recall_screen.dart';
import '../games/memory/object_recall_screen.dart';
import '../games/memory/reverse_sequence_screen.dart';
import '../games/memory/sound_memory_screen.dart';
import '../games/memory/story_recall_screen.dart';
import '../games/memory/symbol_recall_screen.dart';
import '../games/memory/visual_snapshot_screen.dart';
import '../games/memory/word_recall_screen.dart';
import '../games/multitasking/air_traffic_screen.dart';
import '../games/multitasking/control_center_screen.dart';
import '../games/multitasking/dual_arithmetic_screen.dart';
import '../games/multitasking/kitchen_manager_screen.dart';
import '../games/multitasking/memory_reaction_screen.dart';
import '../games/multitasking/signal_manager_screen.dart';
import '../games/multitasking/split_attention_screen.dart';
import '../games/multitasking/train_dispatcher_screen.dart';
import '../games/patterns/color_pattern_screen.dart';
import '../games/patterns/fractal_pattern_screen.dart';
import '../games/patterns/grid_transformation_screen.dart';
import '../games/patterns/hidden_rule_screen.dart';
import '../games/patterns/mosaic_match_screen.dart';
import '../games/patterns/multi_attribute_screen.dart';
import '../games/patterns/pattern_completion_screen.dart';
import '../games/patterns/pattern_sorting_screen.dart';
import '../games/patterns/rhythm_pattern_screen.dart';
import '../games/patterns/sequence_evolution_screen.dart';
import '../games/patterns/symmetry_screen.dart';
import '../games/patterns/tile_pattern_screen.dart';
import '../games/patterns/visual_analogy_screen.dart';
import '../games/problem_solving/bridge_builder_screen.dart';
import '../games/problem_solving/chain_reaction_screen.dart';
import '../games/problem_solving/circuit_puzzle_screen.dart';
import '../games/problem_solving/flow_network_screen.dart';
import '../games/problem_solving/gear_puzzle_screen.dart';
import '../games/problem_solving/limited_moves_screen.dart';
import '../games/problem_solving/pipe_connect_screen.dart';
import '../games/problem_solving/resource_planner_screen.dart';
import '../games/problem_solving/route_optimizer_screen.dart';
import '../games/problem_solving/sliding_puzzle_screen.dart';
import '../games/problem_solving/sokoban_screen.dart';
import '../games/problem_solving/traffic_control_screen.dart';
import '../games/problem_solving/unblock_screen.dart';
import '../games/spatial/block_construction_screen.dart';
import '../games/spatial/isometric_builder_screen.dart';
import '../games/spatial/maze_navigation_screen.dart';
import '../games/spatial/mirror_image_screen.dart';
import '../games/spatial/object_orientation_screen.dart';
import '../games/spatial/paper_folding_screen.dart';
import '../games/spatial/perspective_match_screen.dart';
import '../games/spatial/shadow_match_screen.dart';
import '../games/spatial/shape_assembly_screen.dart';
import '../games/spatial/shape_transformation_screen.dart';
import '../games/spatial/spatial_grid_screen.dart';
import '../games/spatial/tangram_screen.dart';
import '../games/spatial/three_d_rotation_screen.dart';
import '../games/speed/color_rush_screen.dart';
import '../games/speed/direction_rush_screen.dart';
import '../games/speed/flash_compare_screen.dart';
import '../games/speed/number_rush_screen.dart';
import '../games/speed/rapid_sorting_screen.dart';
import '../games/speed/reflex_switch_screen.dart';
import '../games/speed/speed_decision_screen.dart';
import '../games/speed/symbol_sprint_screen.dart';
import '../games/language/word_grid_screen.dart';
import '../games/language/word_guess_screen.dart';
import '../games/language/four_groups_screen.dart';
import '../games/language/brevity_screen.dart';
import '../games/language/word_ladder_screen.dart';
import '../games/language/letter_hive_screen.dart';
import '../games/language/mini_crossword_screen.dart';
import '../games/language/theme_search_screen.dart';
import '../games/logic/nonogram_screen.dart';
import '../games/logic/logic_mines_screen.dart';
import '../games/logic/takuzu_screen.dart';
import '../games/logic/futoshiki_screen.dart';
import '../games/logic/skyscrapers_screen.dart';
import '../games/logic/akari_screen.dart';
import '../games/logic/ken_ken_screen.dart';
import '../games/logic/star_battle_screen.dart';
import '../games/logic/mate_in_one_screen.dart';
import '../games/problem_solving/lights_out_screen.dart';
import '../games/math/tile_merge_screen.dart';
import '../games/math/dot_estimate_screen.dart';
import '../games/math/more_or_less_screen.dart';
import '../games/math/make_target_screen.dart';
import '../games/memory/pinball_recall_screen.dart';
import '../games/attention/river_watch_screen.dart';
import '../games/speed/spatial_match_screen.dart';
import '../games/memory/no_repeat_screen.dart';
import '../games/patterns/drum_beat_screen.dart';
import '../games/spatial/tower_stack_screen.dart';
import '../games/problem_solving/number_link_screen.dart';
import '../games/problem_solving/flight_path_screen.dart';
import '../games/logic/odd_one_out_screen.dart';
import '../games/language/anagram_screen.dart';

/// Opens a premium game once access is granted; the screens are the same
/// ones exercised in the debug previews.
Widget premiumGameScreen(
  GameDefinition game, {
  required int seed,
  required ExpansionGameStore store,
  PuzzleLevelStore? levelStore,
}) => switch (game.id) {
  'ATT04' => MovingTargetScreen(initialSeed: seed, store: store),
  'ATT05' => DifferenceHuntScreen(initialSeed: seed, store: store),
  'ATT06' => SymbolScannerScreen(initialSeed: seed, store: store),
  'ATT07' => FocusShiftScreen(initialSeed: seed, store: store),
  'ATT08' => TargetCountingScreen(initialSeed: seed, store: store),
  'ATT09' => IgnoreNoiseScreen(initialSeed: seed, store: store),
  'ATT10' => SelectiveAttentionScreen(initialSeed: seed, store: store),
  'ATT11' => SignalWatchScreen(initialSeed: seed, store: store),
  'ATT12' => TrailConnectScreen(initialSeed: seed, store: store),
  'ATT13' => PeripheralFocusScreen(initialSeed: seed, store: store),
  'ATT14' => VisualFilterScreen(initialSeed: seed, store: store),
  'ATT15' => AttentionSwitchScreen(initialSeed: seed, store: store),
  'LAN03' => SynonymMatchScreen(initialSeed: seed, store: store),
  'LAN04' => AntonymMatchScreen(initialSeed: seed, store: store),
  'LAN05' => WordAssociationScreen(initialSeed: seed, store: store),
  'LAN06' => SentenceOrderScreen(initialSeed: seed, store: store),
  'LAN07' => MissingWordScreen(initialSeed: seed, store: store),
  'LAN08' => ReadingSprintScreen(initialSeed: seed, store: store),
  'LAN09' => ReadingComprehensionScreen(initialSeed: seed, store: store),
  'LAN10' => VocabularyRecallScreen(initialSeed: seed, store: store),
  'LAN11' => SpellingChallengeScreen(initialSeed: seed, store: store),
  'LAN12' => GrammarFixScreen(initialSeed: seed, store: store),
  'LAN13' => WordCategoriesScreen(initialSeed: seed, store: store),
  'LAN14' => VerbalAnalogyScreen(initialSeed: seed, store: store),
  'LAN15' => ContextCluesScreen(initialSeed: seed, store: store),
  'LAN02' => AnagramScreen(initialSeed: seed, store: store),
  'LOG04' => OddOneOutScreen(initialSeed: seed, store: store),
  'LAN16' => WordGridScreen(initialSeed: seed, store: store),
  'LAN17' => WordGuessScreen(initialSeed: seed, store: store),
  'LAN18' => FourGroupsScreen(initialSeed: seed, store: store),
  'LAN19' => BrevityScreen(initialSeed: seed, store: store),
  'LAN20' => WordLadderScreen(initialSeed: seed, store: store),
  'LAN21' => LetterHiveScreen(initialSeed: seed, store: store),
  'LAN22' => MiniCrosswordScreen(initialSeed: seed, store: store),
  'LAN23' => ThemeSearchScreen(initialSeed: seed, store: store),
  'LOG21' => NonogramScreen(
    initialSeed: seed,
    store: store,
    levelStore: levelStore,
  ),
  'LOG03' => SymbolSequenceScreen(initialSeed: seed, store: store),
  'LOG05' => TruthLiesScreen(initialSeed: seed, store: store),
  'LOG07' => ConstraintPuzzleScreen(initialSeed: seed, store: store),
  'LOG08' => CodeBreakerScreen(initialSeed: seed, store: store),
  'LOG09' => BalanceLogicScreen(initialSeed: seed, store: store),
  'LOG10' => OrderPuzzleScreen(initialSeed: seed, store: store),
  'LOG11' => DeductionCardsScreen(initialSeed: seed, store: store),
  'LOG12' => BooleanChallengeScreen(initialSeed: seed, store: store),
  'LOG13' => LogicGatesScreen(initialSeed: seed, store: store),
  'LOG14' => SetTheoryScreen(initialSeed: seed, store: store),
  'LOG15' => ShapeDeductionScreen(initialSeed: seed, store: store),
  'LOG16' => RiverCrossingScreen(initialSeed: seed, store: store),
  'LOG17' => KnightsTourScreen(initialSeed: seed, store: store),
  'LOG18' => DominoLogicScreen(initialSeed: seed, store: store),
  'LOG19' => RuleDiscoveryScreen(initialSeed: seed, store: store),
  'LOG20' => DetectiveLogicScreen(initialSeed: seed, store: store),
  'MAT04' => DivisionMasterScreen(initialSeed: seed, store: store),
  'MAT05' => NumberBalanceScreen(initialSeed: seed, store: store),
  'MAT06' => EquationBuilderScreen(initialSeed: seed, store: store),
  'MAT07' => MissingNumberScreen(initialSeed: seed, store: store),
  'MAT08' => MathSprintScreen(initialSeed: seed, store: store),
  'MAT09' => FractionMatchScreen(initialSeed: seed, store: store),
  'MAT10' => PercentageChallengeScreen(initialSeed: seed, store: store),
  'MAT11' => EstimationScreen(initialSeed: seed, store: store),
  'MAT12' => NumberTowerScreen(initialSeed: seed, store: store),
  'MAT13' => MentalArithmeticScreen(initialSeed: seed, store: store),
  'MAT14' => NumberSortingScreen(initialSeed: seed, store: store),
  'MAT15' => TargetNumberScreen(initialSeed: seed, store: store),
  'MAT16' => PrimeHunterScreen(initialSeed: seed, store: store),
  'MAT17' => MathMatrixScreen(initialSeed: seed, store: store),
  'MAT18' => RatioPuzzleScreen(initialSeed: seed, store: store),
  'MAT19' => ArithmeticPathScreen(initialSeed: seed, store: store),
  'MAT20' => FinancialMathScreen(initialSeed: seed, store: store),
  'MEM05' => NumberRecallScreen(initialSeed: seed, store: store),
  'MEM06' => ColorRecallScreen(initialSeed: seed, store: store),
  'MEM07' => FaceNameScreen(initialSeed: seed, store: store),
  'MEM08' => SoundMemoryScreen(initialSeed: seed, store: store),
  'MEM09' => MemoryPathScreen(initialSeed: seed, store: store),
  'MEM10' => HiddenObjectsScreen(initialSeed: seed, store: store),
  'MEM11' => FlashMemoryScreen(initialSeed: seed, store: store),
  'MEM12' => ReverseSequenceScreen(initialSeed: seed, store: store),
  'MEM13' => SymbolRecallScreen(initialSeed: seed, store: store),
  'MEM14' => StoryRecallScreen(initialSeed: seed, store: store),
  'MEM15' => WordRecallScreen(initialSeed: seed, store: store),
  'MEM16' => DualMemoryScreen(initialSeed: seed, store: store),
  'MEM17' => VisualSnapshotScreen(initialSeed: seed, store: store),
  'MEM18' => LocationRecallScreen(initialSeed: seed, store: store),
  'MEM19' => MemoryMatrixScreen(initialSeed: seed, store: store),
  'MEM20' => NBackScreen(initialSeed: seed, store: store),
  'MUL02' => SplitAttentionScreen(initialSeed: seed, store: store),
  'MUL03' => AirTrafficScreen(initialSeed: seed, store: store),
  'MUL04' => TrainDispatcherScreen(initialSeed: seed, store: store),
  'MUL05' => KitchenManagerScreen(initialSeed: seed, store: store),
  'MUL06' => DualArithmeticScreen(initialSeed: seed, store: store),
  'MUL07' => SignalManagerScreen(initialSeed: seed, store: store),
  'MUL08' => MemoryReactionScreen(initialSeed: seed, store: store),
  'MUL10' => ControlCenterScreen(initialSeed: seed, store: store),
  'PAT03' => ColorPatternScreen(initialSeed: seed, store: store),
  'PAT04' => RhythmPatternScreen(initialSeed: seed, store: store),
  'PAT05' => SymmetryScreen(initialSeed: seed, store: store),
  'PAT06' => PatternCompletionScreen(initialSeed: seed, store: store),
  'PAT07' => MosaicMatchScreen(initialSeed: seed, store: store),
  'PAT08' => FractalPatternScreen(initialSeed: seed, store: store),
  'PAT09' => TilePatternScreen(initialSeed: seed, store: store),
  'PAT10' => VisualAnalogyScreen(initialSeed: seed, store: store),
  'PAT11' => GridTransformationScreen(initialSeed: seed, store: store),
  'PAT12' => HiddenRuleScreen(initialSeed: seed, store: store),
  'PAT13' => PatternSortingScreen(initialSeed: seed, store: store),
  'PAT14' => SequenceEvolutionScreen(initialSeed: seed, store: store),
  'PAT15' => MultiAttributeScreen(initialSeed: seed, store: store),
  'PRB03' => PipeConnectScreen(initialSeed: seed, store: store),
  'PRB04' => FlowNetworkScreen(initialSeed: seed, store: store),
  'PRB05' => SokobanScreen(
    initialSeed: seed,
    store: store,
    levelStore: levelStore,
  ),
  'PRB06' => UnblockScreen(
    initialSeed: seed,
    store: store,
    levelStore: levelStore,
  ),
  'PRB07' => ResourcePlannerScreen(initialSeed: seed, store: store),
  'PRB08' => RouteOptimizerScreen(initialSeed: seed, store: store),
  'PRB09' => BridgeBuilderScreen(initialSeed: seed, store: store),
  'PRB10' => CircuitPuzzleScreen(initialSeed: seed, store: store),
  'PRB11' => SlidingPuzzleScreen(
    initialSeed: seed,
    store: store,
    levelStore: levelStore,
  ),
  'PRB12' => TrafficControlScreen(initialSeed: seed, store: store),
  'PRB13' => GearPuzzleScreen(initialSeed: seed, store: store),
  'PRB14' => ChainReactionScreen(initialSeed: seed, store: store),
  'PRB15' => LimitedMovesScreen(initialSeed: seed, store: store),
  'SPA03' => MirrorImageScreen(initialSeed: seed, store: store),
  'SPA04' => PaperFoldingScreen(initialSeed: seed, store: store),
  'SPA05' => TangramScreen(initialSeed: seed, store: store),
  'SPA06' => ShapeAssemblyScreen(initialSeed: seed, store: store),
  'SPA07' => PerspectiveMatchScreen(initialSeed: seed, store: store),
  'SPA08' => ThreeDRotationScreen(initialSeed: seed, store: store),
  'SPA09' => ShadowMatchScreen(initialSeed: seed, store: store),
  'SPA10' => BlockConstructionScreen(initialSeed: seed, store: store),
  'SPA11' => MazeNavigationScreen(initialSeed: seed, store: store),
  'SPA12' => ObjectOrientationScreen(initialSeed: seed, store: store),
  'SPA13' => SpatialGridScreen(initialSeed: seed, store: store),
  'SPA14' => ShapeTransformationScreen(initialSeed: seed, store: store),
  'SPA15' => IsometricBuilderScreen(initialSeed: seed, store: store),
  'SPD03' => ColorRushScreen(initialSeed: seed, store: store),
  'SPD04' => RapidSortingScreen(initialSeed: seed, store: store),
  'SPD05' => SymbolSprintScreen(initialSeed: seed, store: store),
  'SPD06' => FlashCompareScreen(initialSeed: seed, store: store),
  'SPD07' => SpeedDecisionScreen(initialSeed: seed, store: store),
  'SPD08' => NumberRushScreen(initialSeed: seed, store: store),
  'SPD09' => DirectionRushScreen(initialSeed: seed, store: store),
  'SPD10' => ReflexSwitchScreen(initialSeed: seed, store: store),
  'LOG22' => LogicMinesScreen(initialSeed: seed, store: store),
  'LOG23' => TakuzuScreen(initialSeed: seed, store: store),
  'LOG24' => FutoshikiScreen(initialSeed: seed, store: store),
  'LOG25' => SkyscrapersScreen(
    initialSeed: seed,
    store: store,
    levelStore: levelStore,
  ),
  'LOG26' => AkariScreen(
    initialSeed: seed,
    store: store,
    levelStore: levelStore,
  ),
  'LOG27' => KenKenScreen(
    initialSeed: seed,
    store: store,
    levelStore: levelStore,
  ),
  'LOG28' => StarBattleScreen(
    initialSeed: seed,
    store: store,
    levelStore: levelStore,
  ),
  'LOG29' => MateInOneScreen(initialSeed: seed, store: store),
  'PRB16' => LightsOutScreen(
    initialSeed: seed,
    store: store,
    levelStore: levelStore,
  ),
  'MAT21' => TileMergeScreen(initialSeed: seed, store: store),
  'MAT22' => DotEstimateScreen(initialSeed: seed, store: store),
  'MAT23' => MoreOrLessScreen(initialSeed: seed, store: store),
  'MAT24' => MakeTargetScreen(initialSeed: seed, store: store),
  'MEM21' => PinballRecallScreen(initialSeed: seed, store: store),
  'ATT16' => RiverWatchScreen(initialSeed: seed, store: store),
  'SPD11' => SpatialMatchScreen(initialSeed: seed, store: store),
  'MEM22' => NoRepeatScreen(initialSeed: seed, store: store),
  'PAT16' => DrumBeatScreen(initialSeed: seed, store: store),
  'SPA16' => TowerStackScreen(initialSeed: seed, store: store),
  'PRB18' => NumberLinkScreen(
    initialSeed: seed,
    store: store,
    levelStore: levelStore,
  ),
  'PRB17' => FlightPathScreen(initialSeed: seed, store: store),
  _ when game == GameDefinition.objectRecall => ObjectRecallScreen(
    initialSeed: seed,
    store: store,
  ),
  _ => throw ArgumentError.value(game, 'game', 'Not a premium game'),
};
