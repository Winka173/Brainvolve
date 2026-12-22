import '../../games/framework/puzzle_levels.dart';
import 'dart:async';
import 'dart:convert';

import 'package:drift/drift.dart';

import '../../games/attention/color_conflict_rules.dart';
import '../../games/attention/color_conflict_session.dart';
import '../../games/attention/focus_target_rules.dart';
import '../../games/attention/focus_target_session.dart';
import '../../games/attention/visual_search_rules.dart';
import '../../games/attention/visual_search_session.dart';
import '../../games/framework/active_training_clock.dart';
import '../../games/framework/game_definition.dart';
import '../../games/framework/expansion_game_store.dart';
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
import '../../features/challenge/daily_challenge.dart';
import '../../features/purchases/premium_access.dart';
import '../../features/garden/garden_backup.dart';
import '../../features/garden/garden_layout.dart';
import '../../features/garden/garden_store.dart';
import '../../features/journey/training_progress.dart';
import '../../features/training/daily_training.dart';
import 'app_settings.dart';
import 'game_history.dart';
import 'app_state_backup.dart';
import 'progress_backup.dart';
import 'progression_backup.dart';

part 'completed_game_history_sql.dart';
part 'addition_assessment_sql.dart';
part 'daily_training_sql.dart';
part 'garden_sql.dart';
part 'reference_game_store.dart';
part 'reference_progress_sql.dart';
part 'progression_backup_sql.dart';
part 'training_progress_sql.dart';

final class MemorySqlStore
    with
        _ReferenceGameStore,
        _CompletedGameHistoryStore,
        _DailyTrainingSqlStore,
        _GardenSqlStore,
        _TrainingProgressSqlStore
    implements MemorySessionStore, ProgressBackupStore, AppSettingsStore {
  MemorySqlStore(QueryExecutor executor) : this.open(() => executor);

  MemorySqlStore.open(this._open);

  final FutureOr<QueryExecutor> Function() _open;
  late final AdditionSessionStore additionAssessment = _AdditionAssessmentStore(
    this,
  );
  _SessionDatabase? _database;
  Future<_SessionDatabase>? _opening;

  @override
  Future<_SessionDatabase> _connect() async {
    if (_database case final database?) return database;
    final opening = _opening ??= Future.sync(_open).then(_SessionDatabase.new);
    try {
      return _database = await opening;
    } finally {
      if (identical(_opening, opening)) _opening = null;
    }
  }

  Future<void> close() async {
    final database = _database ?? await _opening;
    await database?.close();
  }

  @override
  Future<T> _transaction<T>(Future<T> Function(_SessionDatabase) action) async {
    final db = await _connect();
    return db.transaction(() => action(db));
  }

  @override
  Future<AppSettings> readSettings() async => _readSettings(await _connect());

  @override
  Future<AppSettings> updateSettings(SettingsChange change) =>
      _transaction((db) async {
        await db.customStatement(
          'INSERT INTO app_settings (id) VALUES (1) ON CONFLICT DO NOTHING',
        );
        await db.customUpdate(
          '''
          UPDATE app_settings SET
            language = coalesce(?, language),
            appearance = coalesce(?, appearance),
            reduce_motion = coalesce(?, reduce_motion),
            sound_effects = coalesce(?, sound_effects),
            high_contrast = coalesce(?, high_contrast),
            text_size = coalesce(?, text_size),
            training_setup_seen = coalesce(?, training_setup_seen),
            training_goal = coalesce(?, training_goal),
            training_duration = coalesce(?, training_duration)
          WHERE id = 1
          ''',
          variables: [
            Variable<String>(change.language?.name),
            Variable<String>(change.appearance?.name),
            Variable<int>(switch (change.reduceMotion) {
              true => 1,
              false => 0,
              null => null,
            }),
            Variable<int>(switch (change.soundEffects) {
              true => 1,
              false => 0,
              null => null,
            }),
            Variable<int>(switch (change.highContrast) {
              true => 1,
              false => 0,
              null => null,
            }),
            Variable<String>(change.textSize?.name),
            Variable<int>(switch (change.trainingSetupSeen) {
              true => 1,
              false => 0,
              null => null,
            }),
            Variable<String>(change.trainingGoal?.name),
            Variable<String>(change.trainingDuration?.name),
          ],
        );
        return _readSettings(db);
      });

  Future<AppSettings> _readSettings(_SessionDatabase db) async {
    final row = await db.customSelect('''
          SELECT language, appearance, reduce_motion, sound_effects, high_contrast,
            text_size, training_setup_seen, training_goal, training_duration
          FROM app_settings WHERE id = 1
          ''').getSingleOrNull();
    if (row == null) return const AppSettings();
    return AppSettings(
      language: AppLanguage.values.byName(row.read<String>('language')),
      appearance: AppAppearance.values.byName(row.read<String>('appearance')),
      reduceMotion: row.read<int>('reduce_motion') == 1,
      soundEffects: row.read<int>('sound_effects') == 1,
      highContrast: row.read<int>('high_contrast') == 1,
      textSize: AppTextSize.values.byName(row.read<String>('text_size')),
      trainingSetupSeen: row.read<int>('training_setup_seen') == 1,
      trainingGoal: TrainingGoal.values.byName(
        row.read<String>('training_goal'),
      ),
      trainingDuration: TrainingDuration.values.byName(
        row.read<String>('training_duration'),
      ),
    );
  }

  @override
  Future<MemorySession?> active() => _read('WHERE completed_ms IS NULL');

  @override
  Future<MemorySession?> latestResult() => _read(
    'WHERE completed_ms IS NOT NULL ORDER BY completed_ms DESC, sequence DESC LIMIT 1',
  );

  @override
  Future<List<MemorySession>> recentSelfPacedResults({
    required int limit,
  }) async {
    RangeError.checkValueInInterval(limit, 1, 100, 'limit');
    final db = await _connect();
    final rows = await db
        .customSelect(
          '''
      SELECT * FROM memory_sessions
      WHERE completed_ms IS NOT NULL AND self_paced = 1
      ORDER BY completed_ms DESC, sequence DESC LIMIT ?
      ''',
          variables: [Variable<int>(limit)],
        )
        .get();
    return rows.map(_decodeRow).toList(growable: false);
  }

  @override
  Future<ProgressBackup> exportProgress() => _transaction((db) async {
    final assessment = await _additionAssessments.export(db);
    final rows = await db
        .customSelect(
          'SELECT * FROM memory_sessions ORDER BY sequence LIMIT ?',
          variables: [const Variable<int>(ProgressBackup.maxSetSessions + 1)],
        )
        .get();
    if (rows.length > ProgressBackup.maxSetSessions) {
      throw const BackupTooLarge();
    }
    return ProgressBackup(
      rows.map(_backupEntry),
      logicSessions: await _logicSessions.export(db),
      colorSessions: await _colorSessions.export(db),
      additionSessions: await _additionSessions.export(db),
      rotationSessions: await _rotationSessions.export(db),
      reactionSessions: await _reactionSessions.export(db),
      wordSessions: await _wordSessions.export(db),
      waterSessions: await _waterSessions.export(db),
      patternSessions: await _patternSessions.export(db),
      dualSessions: await _dualSessions.export(db),
      sequenceSessions: await _sequenceSessions.export(db),
      cardMatchSessions: await _cardMatches.export(db),
      numberSequenceSessions: await _numberSequences.export(db),
      oddOneOutSessions: await _oddOneOuts.export(db),
      sudokuSessions: await _sudokuSessions.export(db),
      focusTargetSessions: await _focusTargets.export(db),
      visualSearchSessions: await _visualSearches.export(db),
      subtractionSessions: await _subtractions.export(db),
      multiplicationSessions: await _multiplications.export(db),
      cubeCountingSessions: await _cubeCountingSessions.export(db),
      quickMatchSessions: await _quickMatches.export(db),
      hanoiSessions: await _hanoiSessions.export(db),
      shapeSequenceSessions: await _shapeSequences.export(db),
      taskSwitchingSessions: await _taskSwitches.export(db),
      anagramSessions: await _anagrams.export(db),
      objectRecallSessions: await _objectRecall.export(db),
      numberRecallSessions: await _numberRecall.export(db),
      colorRecallSessions: await _colorRecall.export(db),
      faceNameSessions: await _faceNames.export(db),
      soundMemorySessions: await _soundMemories.export(db),
      memoryPathSessions: await _memoryPaths.export(db),
      hiddenObjectsSessions: await _hiddenObjects.export(db),
      flashMemorySessions: await _flashMemories.export(db),
      reverseSequenceSessions: await _reverseSequences.export(db),
      symbolRecallSessions: await _symbolRecalls.export(db),
      storyRecallSessions: await _storyRecalls.export(db),
      wordRecallSessions: await _wordRecalls.export(db),
      dualMemorySessions: await _dualMemorySessions.export(db),
      visualSnapshotSessions: await _visualSnapshots.export(db),
      locationRecallSessions: await _locationRecalls.export(db),
      memoryMatrixSessions: await _memoryMatrices.export(db),
      nBackSessions: await _nBackSessions.export(db),
      symbolSequenceSessions: await _symbolSequenceSessions.export(db),
      truthLiesSessions: await _truthLiesSessions.export(db),
      constraintPuzzleSessions: await _constraintPuzzleSessions.export(db),
      codeBreakerSessions: await _codeBreakerSessions.export(db),
      balanceLogicSessions: await _balanceLogicSessions.export(db),
      orderPuzzleSessions: await _orderPuzzleSessions.export(db),
      deductionCardsSessions: await _deductionCardsSessions.export(db),
      booleanChallengeSessions: await _booleanChallengeSessions.export(db),
      logicGatesSessions: await _logicGatesSessions.export(db),
      setTheorySessions: await _setTheorySessions.export(db),
      shapeDeductionSessions: await _shapeDeductionSessions.export(db),
      riverCrossingSessions: await _riverCrossingSessions.export(db),
      knightsTourSessions: await _knightsTourSessions.export(db),
      dominoLogicSessions: await _dominoLogicSessions.export(db),
      ruleDiscoverySessions: await _ruleDiscoverySessions.export(db),
      detectiveLogicSessions: await _detectiveLogicSessions.export(db),
      movingTargetSessions: await _movingTargetSessions.export(db),
      differenceHuntSessions: await _differenceHuntSessions.export(db),
      symbolScannerSessions: await _symbolScannerSessions.export(db),
      focusShiftSessions: await _focusShiftSessions.export(db),
      targetCountingSessions: await _targetCountingSessions.export(db),
      ignoreNoiseSessions: await _ignoreNoiseSessions.export(db),
      selectiveAttentionSessions: await _selectiveAttentionSessions.export(db),
      signalWatchSessions: await _signalWatchSessions.export(db),
      trailConnectSessions: await _trailConnectSessions.export(db),
      peripheralFocusSessions: await _peripheralFocusSessions.export(db),
      visualFilterSessions: await _visualFilterSessions.export(db),
      attentionSwitchSessions: await _attentionSwitchSessions.export(db),
      divisionMasterSessions: await _divisionMasterSessions.export(db),
      numberBalanceSessions: await _numberBalanceSessions.export(db),
      equationBuilderSessions: await _equationBuilderSessions.export(db),
      missingNumberSessions: await _missingNumberSessions.export(db),
      mathSprintSessions: await _mathSprintSessions.export(db),
      fractionMatchSessions: await _fractionMatchSessions.export(db),
      percentageChallengeSessions: await _percentageChallengeSessions.export(
        db,
      ),
      estimationSessions: await _estimationSessions.export(db),
      numberTowerSessions: await _numberTowerSessions.export(db),
      mentalArithmeticSessions: await _mentalArithmeticSessions.export(db),
      numberSortingSessions: await _numberSortingSessions.export(db),
      targetNumberSessions: await _targetNumberSessions.export(db),
      primeHunterSessions: await _primeHunterSessions.export(db),
      mathMatrixSessions: await _mathMatrixSessions.export(db),
      ratioPuzzleSessions: await _ratioPuzzleSessions.export(db),
      arithmeticPathSessions: await _arithmeticPathSessions.export(db),
      financialMathSessions: await _financialMathSessions.export(db),
      mirrorImageSessions: await _mirrorImageSessions.export(db),
      paperFoldingSessions: await _paperFoldingSessions.export(db),
      tangramSessions: await _tangramSessions.export(db),
      shapeAssemblySessions: await _shapeAssemblySessions.export(db),
      perspectiveMatchSessions: await _perspectiveMatchSessions.export(db),
      threeDRotationSessions: await _threeDRotationSessions.export(db),
      shadowMatchSessions: await _shadowMatchSessions.export(db),
      blockConstructionSessions: await _blockConstructionSessions.export(db),
      mazeNavigationSessions: await _mazeNavigationSessions.export(db),
      objectOrientationSessions: await _objectOrientationSessions.export(db),
      spatialGridSessions: await _spatialGridSessions.export(db),
      shapeTransformationSessions: await _shapeTransformationSessions.export(
        db,
      ),
      isometricBuilderSessions: await _isometricBuilderSessions.export(db),
      colorRushSessions: await _colorRushSessions.export(db),
      rapidSortingSessions: await _rapidSortingSessions.export(db),
      symbolSprintSessions: await _symbolSprintSessions.export(db),
      flashCompareSessions: await _flashCompareSessions.export(db),
      speedDecisionSessions: await _speedDecisionSessions.export(db),
      numberRushSessions: await _numberRushSessions.export(db),
      directionRushSessions: await _directionRushSessions.export(db),
      reflexSwitchSessions: await _reflexSwitchSessions.export(db),
      colorPatternSessions: await _colorPatternSessions.export(db),
      rhythmPatternSessions: await _rhythmPatternSessions.export(db),
      symmetrySessions: await _symmetrySessions.export(db),
      patternCompletionSessions: await _patternCompletionSessions.export(db),
      mosaicMatchSessions: await _mosaicMatchSessions.export(db),
      fractalPatternSessions: await _fractalPatternSessions.export(db),
      tilePatternSessions: await _tilePatternSessions.export(db),
      visualAnalogySessions: await _visualAnalogySessions.export(db),
      gridTransformationSessions: await _gridTransformationSessions.export(db),
      hiddenRuleSessions: await _hiddenRuleSessions.export(db),
      patternSortingSessions: await _patternSortingSessions.export(db),
      sequenceEvolutionSessions: await _sequenceEvolutionSessions.export(db),
      multiAttributeSessions: await _multiAttributeSessions.export(db),
      pipeConnectSessions: await _pipeConnectSessions.export(db),
      flowNetworkSessions: await _flowNetworkSessions.export(db),
      sokobanSessions: await _sokobanSessions.export(db),
      unblockSessions: await _unblockSessions.export(db),
      resourcePlannerSessions: await _resourcePlannerSessions.export(db),
      routeOptimizerSessions: await _routeOptimizerSessions.export(db),
      bridgeBuilderSessions: await _bridgeBuilderSessions.export(db),
      circuitPuzzleSessions: await _circuitPuzzleSessions.export(db),
      slidingPuzzleSessions: await _slidingPuzzleSessions.export(db),
      trafficControlSessions: await _trafficControlSessions.export(db),
      gearPuzzleSessions: await _gearPuzzleSessions.export(db),
      chainReactionSessions: await _chainReactionSessions.export(db),
      limitedMovesSessions: await _limitedMovesSessions.export(db),
      splitAttentionSessions: await _splitAttentionSessions.export(db),
      airTrafficSessions: await _airTrafficSessions.export(db),
      trainDispatcherSessions: await _trainDispatcherSessions.export(db),
      kitchenManagerSessions: await _kitchenManagerSessions.export(db),
      dualArithmeticSessions: await _dualArithmeticSessions.export(db),
      signalManagerSessions: await _signalManagerSessions.export(db),
      memoryReactionSessions: await _memoryReactionSessions.export(db),
      controlCenterSessions: await _controlCenterSessions.export(db),
      synonymMatchSessions: await _synonymMatchSessions.export(db),
      antonymMatchSessions: await _antonymMatchSessions.export(db),
      wordAssociationSessions: await _wordAssociationSessions.export(db),
      sentenceOrderSessions: await _sentenceOrderSessions.export(db),
      missingWordSessions: await _missingWordSessions.export(db),
      readingSprintSessions: await _readingSprintSessions.export(db),
      readingComprehensionSessions: await _readingComprehensionSessions.export(
        db,
      ),
      vocabularyRecallSessions: await _vocabularyRecallSessions.export(db),
      spellingChallengeSessions: await _spellingChallengeSessions.export(db),
      grammarFixSessions: await _grammarFixSessions.export(db),
      wordCategoriesSessions: await _wordCategoriesSessions.export(db),
      verbalAnalogySessions: await _verbalAnalogySessions.export(db),
      contextCluesSessions: await _contextCluesSessions.export(db),
      wordGridSessions: await _wordGridSessions.export(db),
      wordGuessSessions: await _wordGuessSessions.export(db),
      fourGroupsSessions: await _fourGroupsSessions.export(db),
      brevitySessions: await _brevitySessions.export(db),
      wordLadderSessions: await _wordLadderSessions.export(db),
      letterHiveSessions: await _letterHiveSessions.export(db),
      miniCrosswordSessions: await _miniCrosswordSessions.export(db),
      themeSearchSessions: await _themeSearchSessions.export(db),
      nonogramSessions: await _nonogramSessions.export(db),
      logicMinesSessions: await _logicMinesSessions.export(db),
      takuzuSessions: await _takuzuSessions.export(db),
      futoshikiSessions: await _futoshikiSessions.export(db),
      skyscrapersSessions: await _skyscrapersSessions.export(db),
      akariSessions: await _akariSessions.export(db),
      kenKenSessions: await _kenKenSessions.export(db),
      starBattleSessions: await _starBattleSessions.export(db),
      mateInOneSessions: await _mateInOneSessions.export(db),
      lightsOutSessions: await _lightsOutSessions.export(db),
      tileMergeSessions: await _tileMergeSessions.export(db),
      dotEstimateSessions: await _dotEstimateSessions.export(db),
      moreOrLessSessions: await _moreOrLessSessions.export(db),
      makeTargetSessions: await _makeTargetSessions.export(db),
      pinballRecallSessions: await _pinballRecallSessions.export(db),
      riverWatchSessions: await _riverWatchSessions.export(db),
      spatialMatchSessions: await _spatialMatchSessions.export(db),
      noRepeatSessions: await _noRepeatSessions.export(db),
      drumBeatSessions: await _drumBeatSessions.export(db),
      towerStackSessions: await _towerStackSessions.export(db),
      numberLinkSessions: await _numberLinkSessions.export(db),
      flightPathSessions: await _flightPathSessions.export(db),
      garden: await _exportGarden(db),
      progression: await _exportProgression(db),
      additionAssessments: assessment.isEmpty ? null : assessment,
      appState: await _exportAppState(db),
    );
  });

  static Future<AppStateBackup?> _exportAppState(_SessionDatabase db) async {
    final rows = await db
        .customSelect('SELECT key, value FROM app_state ORDER BY key')
        .get();
    final entries = {
      for (final row in rows)
        if (AppStateBackup.shareable(row.read<String>('key')))
          row.read<String>('key'): row.read<String>('value'),
    };
    // Like the other documents, the format only rises to v19 when there is
    // something to carry.
    return entries.isEmpty ? null : AppStateBackup(entries);
  }

  /// Replace drops this device's shareable rows first; merge keeps local
  /// settings and unions level progress and favourites.
  static Future<void> _restoreAppState(
    _SessionDatabase db,
    AppStateBackup backup,
    RestoreMode mode,
  ) async {
    final local = {
      for (final row
          in await db.customSelect('SELECT key, value FROM app_state').get())
        row.read<String>('key'): row.read<String>('value'),
    };
    if (mode == RestoreMode.replace) {
      for (final key in local.keys.where(AppStateBackup.shareable)) {
        await db.customStatement('DELETE FROM app_state WHERE key = ?', [key]);
      }
      local.clear();
    }
    for (final MapEntry(:key, :value) in backup.entries.entries) {
      await db.customStatement(
        '''
        INSERT INTO app_state (key, value) VALUES (?, ?)
        ON CONFLICT (key) DO UPDATE SET value = excluded.value
        ''',
        [key, AppStateBackup.merge(key, local[key], value)],
      );
    }
  }

  @override
  Future<void> resetLocalProgress() => _transaction((db) async {
    await db.batch((batch) {
      batch.customStatement('DELETE FROM daily_training');
      batch.customStatement('DELETE FROM training_rewards');
      batch.customStatement('DELETE FROM garden_state');
      batch.customStatement('DELETE FROM reference_sessions');
      batch.customStatement(
        'DELETE FROM ${_ReferenceScope.additionAssessment.table}',
      );
      batch.customStatement('DELETE FROM memory_sessions');
      // Like a new device: the next cloud backup is refused until the user
      // restores, instead of replacing the full copy with an empty one.
      batch.customStatement(
        "DELETE FROM app_state WHERE key GLOB 'text.cloud_*'",
      );
    });
  });

  @override
  Future<RestoreReport> restoreProgress(
    ProgressBackup backup,
    RestoreMode mode,
  ) => _transaction((db) async {
    final memory = await _restoreMemory(db, backup, mode);
    final logic = await _logicSessions.restore(
      db,
      backup.logicSessions,
      mode,
      _shouldAdvanceLogic,
    );
    final color = await _colorSessions.restore(
      db,
      backup.colorSessions,
      mode,
      _shouldAdvanceOrdered<ColorSession>,
    );
    final addition = await _additionSessions.restore(
      db,
      backup.additionSessions,
      mode,
      _shouldAdvanceOrdered<AdditionSession>,
    );
    final rotation = await _rotationSessions.restore(
      db,
      backup.rotationSessions,
      mode,
      _shouldAdvanceOrdered<RotationSession>,
    );
    final reaction = await _reactionSessions.restore(
      db,
      backup.reactionSessions,
      mode,
      _shouldAdvanceOrdered<ReactionSession>,
    );
    final words = await _wordSessions.restore(
      db,
      backup.wordSessions,
      mode,
      _shouldAdvanceOrdered<WordSession>,
    );
    final water = await _waterSessions.restore(
      db,
      backup.waterSessions,
      mode,
      _shouldAdvanceOrdered<WaterSession>,
    );
    final storyRecall = await _storyRecalls.restore(
      db,
      backup.storyRecallSessions,
      mode,
      _shouldAdvanceOrdered<StoryRecallSession>,
    );
    final wordRecall = await _wordRecalls.restore(
      db,
      backup.wordRecallSessions,
      mode,
      _shouldAdvanceOrdered<WordRecallSession>,
    );
    final dualMemory = await _dualMemorySessions.restore(
      db,
      backup.dualMemorySessions,
      mode,
      _shouldAdvanceOrdered<DualMemorySession>,
    );
    final visualSnapshot = await _visualSnapshots.restore(
      db,
      backup.visualSnapshotSessions,
      mode,
      _shouldAdvanceOrdered<VisualSnapshotSession>,
    );
    final locationRecall = await _locationRecalls.restore(
      db,
      backup.locationRecallSessions,
      mode,
      _shouldAdvanceOrdered<LocationRecallSession>,
    );
    final memoryMatrix = await _memoryMatrices.restore(
      db,
      backup.memoryMatrixSessions,
      mode,
      _shouldAdvanceOrdered<MemoryMatrixSession>,
    );
    final nBack = await _nBackSessions.restore(
      db,
      backup.nBackSessions,
      mode,
      _shouldAdvanceOrdered<NBackSession>,
    );
    final symbolSequence = await _symbolSequenceSessions.restore(
      db,
      backup.symbolSequenceSessions,
      mode,
      _shouldAdvanceOrdered<SymbolSequenceSession>,
    );
    final truthLies = await _truthLiesSessions.restore(
      db,
      backup.truthLiesSessions,
      mode,
      _shouldAdvanceOrdered<TruthLiesSession>,
    );
    final constraintPuzzle = await _constraintPuzzleSessions.restore(
      db,
      backup.constraintPuzzleSessions,
      mode,
      _shouldAdvanceOrdered<ConstraintPuzzleSession>,
    );
    final codeBreaker = await _codeBreakerSessions.restore(
      db,
      backup.codeBreakerSessions,
      mode,
      _shouldAdvanceOrdered<CodeBreakerSession>,
    );
    final balanceLogic = await _balanceLogicSessions.restore(
      db,
      backup.balanceLogicSessions,
      mode,
      _shouldAdvanceOrdered<BalanceLogicSession>,
    );
    final orderPuzzle = await _orderPuzzleSessions.restore(
      db,
      backup.orderPuzzleSessions,
      mode,
      _shouldAdvanceOrdered<OrderPuzzleSession>,
    );
    final deductionCards = await _deductionCardsSessions.restore(
      db,
      backup.deductionCardsSessions,
      mode,
      _shouldAdvanceOrdered<DeductionCardsSession>,
    );
    final booleanChallenge = await _booleanChallengeSessions.restore(
      db,
      backup.booleanChallengeSessions,
      mode,
      _shouldAdvanceOrdered<BooleanChallengeSession>,
    );
    final logicGates = await _logicGatesSessions.restore(
      db,
      backup.logicGatesSessions,
      mode,
      _shouldAdvanceOrdered<LogicGatesSession>,
    );
    final setTheory = await _setTheorySessions.restore(
      db,
      backup.setTheorySessions,
      mode,
      _shouldAdvanceOrdered<SetTheorySession>,
    );
    final shapeDeduction = await _shapeDeductionSessions.restore(
      db,
      backup.shapeDeductionSessions,
      mode,
      _shouldAdvanceOrdered<ShapeDeductionSession>,
    );
    final riverCrossing = await _riverCrossingSessions.restore(
      db,
      backup.riverCrossingSessions,
      mode,
      _shouldAdvanceOrdered<RiverCrossingSession>,
    );
    final knightsTour = await _knightsTourSessions.restore(
      db,
      backup.knightsTourSessions,
      mode,
      _shouldAdvanceOrdered<KnightsTourSession>,
    );
    final dominoLogic = await _dominoLogicSessions.restore(
      db,
      backup.dominoLogicSessions,
      mode,
      _shouldAdvanceOrdered<DominoLogicSession>,
    );
    final ruleDiscovery = await _ruleDiscoverySessions.restore(
      db,
      backup.ruleDiscoverySessions,
      mode,
      _shouldAdvanceOrdered<RuleDiscoverySession>,
    );
    final detectiveLogic = await _detectiveLogicSessions.restore(
      db,
      backup.detectiveLogicSessions,
      mode,
      _shouldAdvanceOrdered<DetectiveLogicSession>,
    );
    final movingTarget = await _movingTargetSessions.restore(
      db,
      backup.movingTargetSessions,
      mode,
      _shouldAdvanceOrdered<MovingTargetSession>,
    );
    final differenceHunt = await _differenceHuntSessions.restore(
      db,
      backup.differenceHuntSessions,
      mode,
      _shouldAdvanceOrdered<DifferenceHuntSession>,
    );
    final symbolScanner = await _symbolScannerSessions.restore(
      db,
      backup.symbolScannerSessions,
      mode,
      _shouldAdvanceOrdered<SymbolScannerSession>,
    );
    final focusShift = await _focusShiftSessions.restore(
      db,
      backup.focusShiftSessions,
      mode,
      _shouldAdvanceOrdered<FocusShiftSession>,
    );
    final targetCounting = await _targetCountingSessions.restore(
      db,
      backup.targetCountingSessions,
      mode,
      _shouldAdvanceOrdered<TargetCountingSession>,
    );
    final ignoreNoise = await _ignoreNoiseSessions.restore(
      db,
      backup.ignoreNoiseSessions,
      mode,
      _shouldAdvanceOrdered<IgnoreNoiseSession>,
    );
    final selectiveAttention = await _selectiveAttentionSessions.restore(
      db,
      backup.selectiveAttentionSessions,
      mode,
      _shouldAdvanceOrdered<SelectiveAttentionSession>,
    );
    final signalWatch = await _signalWatchSessions.restore(
      db,
      backup.signalWatchSessions,
      mode,
      _shouldAdvanceOrdered<SignalWatchSession>,
    );
    final trailConnect = await _trailConnectSessions.restore(
      db,
      backup.trailConnectSessions,
      mode,
      _shouldAdvanceOrdered<TrailConnectSession>,
    );
    final peripheralFocus = await _peripheralFocusSessions.restore(
      db,
      backup.peripheralFocusSessions,
      mode,
      _shouldAdvanceOrdered<PeripheralFocusSession>,
    );
    final visualFilter = await _visualFilterSessions.restore(
      db,
      backup.visualFilterSessions,
      mode,
      _shouldAdvanceOrdered<VisualFilterSession>,
    );
    final attentionSwitch = await _attentionSwitchSessions.restore(
      db,
      backup.attentionSwitchSessions,
      mode,
      _shouldAdvanceOrdered<AttentionSwitchSession>,
    );
    final divisionMaster = await _divisionMasterSessions.restore(
      db,
      backup.divisionMasterSessions,
      mode,
      _shouldAdvanceOrdered<DivisionMasterSession>,
    );
    final numberBalance = await _numberBalanceSessions.restore(
      db,
      backup.numberBalanceSessions,
      mode,
      _shouldAdvanceOrdered<NumberBalanceSession>,
    );
    final equationBuilder = await _equationBuilderSessions.restore(
      db,
      backup.equationBuilderSessions,
      mode,
      _shouldAdvanceOrdered<EquationBuilderSession>,
    );
    final missingNumber = await _missingNumberSessions.restore(
      db,
      backup.missingNumberSessions,
      mode,
      _shouldAdvanceOrdered<MissingNumberSession>,
    );
    final mathSprint = await _mathSprintSessions.restore(
      db,
      backup.mathSprintSessions,
      mode,
      _shouldAdvanceOrdered<MathSprintSession>,
    );
    final fractionMatch = await _fractionMatchSessions.restore(
      db,
      backup.fractionMatchSessions,
      mode,
      _shouldAdvanceOrdered<FractionMatchSession>,
    );
    final percentageChallenge = await _percentageChallengeSessions.restore(
      db,
      backup.percentageChallengeSessions,
      mode,
      _shouldAdvanceOrdered<PercentageChallengeSession>,
    );
    final estimation = await _estimationSessions.restore(
      db,
      backup.estimationSessions,
      mode,
      _shouldAdvanceOrdered<EstimationSession>,
    );
    final numberTower = await _numberTowerSessions.restore(
      db,
      backup.numberTowerSessions,
      mode,
      _shouldAdvanceOrdered<NumberTowerSession>,
    );
    final mentalArithmetic = await _mentalArithmeticSessions.restore(
      db,
      backup.mentalArithmeticSessions,
      mode,
      _shouldAdvanceOrdered<MentalArithmeticSession>,
    );
    final numberSorting = await _numberSortingSessions.restore(
      db,
      backup.numberSortingSessions,
      mode,
      _shouldAdvanceOrdered<NumberSortingSession>,
    );
    final targetNumber = await _targetNumberSessions.restore(
      db,
      backup.targetNumberSessions,
      mode,
      _shouldAdvanceOrdered<TargetNumberSession>,
    );
    final primeHunter = await _primeHunterSessions.restore(
      db,
      backup.primeHunterSessions,
      mode,
      _shouldAdvanceOrdered<PrimeHunterSession>,
    );
    final mathMatrix = await _mathMatrixSessions.restore(
      db,
      backup.mathMatrixSessions,
      mode,
      _shouldAdvanceOrdered<MathMatrixSession>,
    );
    final ratioPuzzle = await _ratioPuzzleSessions.restore(
      db,
      backup.ratioPuzzleSessions,
      mode,
      _shouldAdvanceOrdered<RatioPuzzleSession>,
    );
    final arithmeticPath = await _arithmeticPathSessions.restore(
      db,
      backup.arithmeticPathSessions,
      mode,
      _shouldAdvanceOrdered<ArithmeticPathSession>,
    );
    final financialMath = await _financialMathSessions.restore(
      db,
      backup.financialMathSessions,
      mode,
      _shouldAdvanceOrdered<FinancialMathSession>,
    );
    final mirrorImage = await _mirrorImageSessions.restore(
      db,
      backup.mirrorImageSessions,
      mode,
      _shouldAdvanceOrdered<MirrorImageSession>,
    );
    final paperFolding = await _paperFoldingSessions.restore(
      db,
      backup.paperFoldingSessions,
      mode,
      _shouldAdvanceOrdered<PaperFoldingSession>,
    );
    final tangram = await _tangramSessions.restore(
      db,
      backup.tangramSessions,
      mode,
      _shouldAdvanceOrdered<TangramSession>,
    );
    final shapeAssembly = await _shapeAssemblySessions.restore(
      db,
      backup.shapeAssemblySessions,
      mode,
      _shouldAdvanceOrdered<ShapeAssemblySession>,
    );
    final perspectiveMatch = await _perspectiveMatchSessions.restore(
      db,
      backup.perspectiveMatchSessions,
      mode,
      _shouldAdvanceOrdered<PerspectiveMatchSession>,
    );
    final threeDRotation = await _threeDRotationSessions.restore(
      db,
      backup.threeDRotationSessions,
      mode,
      _shouldAdvanceOrdered<ThreeDRotationSession>,
    );
    final shadowMatch = await _shadowMatchSessions.restore(
      db,
      backup.shadowMatchSessions,
      mode,
      _shouldAdvanceOrdered<ShadowMatchSession>,
    );
    final blockConstruction = await _blockConstructionSessions.restore(
      db,
      backup.blockConstructionSessions,
      mode,
      _shouldAdvanceOrdered<BlockConstructionSession>,
    );
    final mazeNavigation = await _mazeNavigationSessions.restore(
      db,
      backup.mazeNavigationSessions,
      mode,
      _shouldAdvanceOrdered<MazeNavigationSession>,
    );
    final objectOrientation = await _objectOrientationSessions.restore(
      db,
      backup.objectOrientationSessions,
      mode,
      _shouldAdvanceOrdered<ObjectOrientationSession>,
    );
    final spatialGrid = await _spatialGridSessions.restore(
      db,
      backup.spatialGridSessions,
      mode,
      _shouldAdvanceOrdered<SpatialGridSession>,
    );
    final shapeTransformation = await _shapeTransformationSessions.restore(
      db,
      backup.shapeTransformationSessions,
      mode,
      _shouldAdvanceOrdered<ShapeTransformationSession>,
    );
    final isometricBuilder = await _isometricBuilderSessions.restore(
      db,
      backup.isometricBuilderSessions,
      mode,
      _shouldAdvanceOrdered<IsometricBuilderSession>,
    );
    final colorRush = await _colorRushSessions.restore(
      db,
      backup.colorRushSessions,
      mode,
      _shouldAdvanceOrdered<ColorRushSession>,
    );
    final rapidSorting = await _rapidSortingSessions.restore(
      db,
      backup.rapidSortingSessions,
      mode,
      _shouldAdvanceOrdered<RapidSortingSession>,
    );
    final symbolSprint = await _symbolSprintSessions.restore(
      db,
      backup.symbolSprintSessions,
      mode,
      _shouldAdvanceOrdered<SymbolSprintSession>,
    );
    final flashCompare = await _flashCompareSessions.restore(
      db,
      backup.flashCompareSessions,
      mode,
      _shouldAdvanceOrdered<FlashCompareSession>,
    );
    final speedDecision = await _speedDecisionSessions.restore(
      db,
      backup.speedDecisionSessions,
      mode,
      _shouldAdvanceOrdered<SpeedDecisionSession>,
    );
    final numberRush = await _numberRushSessions.restore(
      db,
      backup.numberRushSessions,
      mode,
      _shouldAdvanceOrdered<NumberRushSession>,
    );
    final directionRush = await _directionRushSessions.restore(
      db,
      backup.directionRushSessions,
      mode,
      _shouldAdvanceOrdered<DirectionRushSession>,
    );
    final reflexSwitch = await _reflexSwitchSessions.restore(
      db,
      backup.reflexSwitchSessions,
      mode,
      _shouldAdvanceOrdered<ReflexSwitchSession>,
    );
    final colorPattern = await _colorPatternSessions.restore(
      db,
      backup.colorPatternSessions,
      mode,
      _shouldAdvanceOrdered<ColorPatternSession>,
    );
    final rhythmPattern = await _rhythmPatternSessions.restore(
      db,
      backup.rhythmPatternSessions,
      mode,
      _shouldAdvanceOrdered<RhythmPatternSession>,
    );
    final symmetry = await _symmetrySessions.restore(
      db,
      backup.symmetrySessions,
      mode,
      _shouldAdvanceOrdered<SymmetrySession>,
    );
    final patternCompletion = await _patternCompletionSessions.restore(
      db,
      backup.patternCompletionSessions,
      mode,
      _shouldAdvanceOrdered<PatternCompletionSession>,
    );
    final mosaicMatch = await _mosaicMatchSessions.restore(
      db,
      backup.mosaicMatchSessions,
      mode,
      _shouldAdvanceOrdered<MosaicMatchSession>,
    );
    final fractalPattern = await _fractalPatternSessions.restore(
      db,
      backup.fractalPatternSessions,
      mode,
      _shouldAdvanceOrdered<FractalPatternSession>,
    );
    final tilePattern = await _tilePatternSessions.restore(
      db,
      backup.tilePatternSessions,
      mode,
      _shouldAdvanceOrdered<TilePatternSession>,
    );
    final visualAnalogy = await _visualAnalogySessions.restore(
      db,
      backup.visualAnalogySessions,
      mode,
      _shouldAdvanceOrdered<VisualAnalogySession>,
    );
    final gridTransformation = await _gridTransformationSessions.restore(
      db,
      backup.gridTransformationSessions,
      mode,
      _shouldAdvanceOrdered<GridTransformationSession>,
    );
    final hiddenRule = await _hiddenRuleSessions.restore(
      db,
      backup.hiddenRuleSessions,
      mode,
      _shouldAdvanceOrdered<HiddenRuleSession>,
    );
    final patternSorting = await _patternSortingSessions.restore(
      db,
      backup.patternSortingSessions,
      mode,
      _shouldAdvanceOrdered<PatternSortingSession>,
    );
    final sequenceEvolution = await _sequenceEvolutionSessions.restore(
      db,
      backup.sequenceEvolutionSessions,
      mode,
      _shouldAdvanceOrdered<SequenceEvolutionSession>,
    );
    final multiAttribute = await _multiAttributeSessions.restore(
      db,
      backup.multiAttributeSessions,
      mode,
      _shouldAdvanceOrdered<MultiAttributeSession>,
    );
    final pipeConnect = await _pipeConnectSessions.restore(
      db,
      backup.pipeConnectSessions,
      mode,
      _shouldAdvanceOrdered<PipeConnectSession>,
    );
    final flowNetwork = await _flowNetworkSessions.restore(
      db,
      backup.flowNetworkSessions,
      mode,
      _shouldAdvanceOrdered<FlowNetworkSession>,
    );
    final sokoban = await _sokobanSessions.restore(
      db,
      backup.sokobanSessions,
      mode,
      _shouldAdvanceOrdered<SokobanSession>,
    );
    final unblock = await _unblockSessions.restore(
      db,
      backup.unblockSessions,
      mode,
      _shouldAdvanceOrdered<UnblockSession>,
    );
    final resourcePlanner = await _resourcePlannerSessions.restore(
      db,
      backup.resourcePlannerSessions,
      mode,
      _shouldAdvanceOrdered<ResourcePlannerSession>,
    );
    final routeOptimizer = await _routeOptimizerSessions.restore(
      db,
      backup.routeOptimizerSessions,
      mode,
      _shouldAdvanceOrdered<RouteOptimizerSession>,
    );
    final bridgeBuilder = await _bridgeBuilderSessions.restore(
      db,
      backup.bridgeBuilderSessions,
      mode,
      _shouldAdvanceOrdered<BridgeBuilderSession>,
    );
    final circuitPuzzle = await _circuitPuzzleSessions.restore(
      db,
      backup.circuitPuzzleSessions,
      mode,
      _shouldAdvanceOrdered<CircuitPuzzleSession>,
    );
    final slidingPuzzle = await _slidingPuzzleSessions.restore(
      db,
      backup.slidingPuzzleSessions,
      mode,
      _shouldAdvanceOrdered<SlidingPuzzleSession>,
    );
    final trafficControl = await _trafficControlSessions.restore(
      db,
      backup.trafficControlSessions,
      mode,
      _shouldAdvanceOrdered<TrafficControlSession>,
    );
    final gearPuzzle = await _gearPuzzleSessions.restore(
      db,
      backup.gearPuzzleSessions,
      mode,
      _shouldAdvanceOrdered<GearPuzzleSession>,
    );
    final chainReaction = await _chainReactionSessions.restore(
      db,
      backup.chainReactionSessions,
      mode,
      _shouldAdvanceOrdered<ChainReactionSession>,
    );
    final limitedMoves = await _limitedMovesSessions.restore(
      db,
      backup.limitedMovesSessions,
      mode,
      _shouldAdvanceOrdered<LimitedMovesSession>,
    );
    final splitAttention = await _splitAttentionSessions.restore(
      db,
      backup.splitAttentionSessions,
      mode,
      _shouldAdvanceOrdered<SplitAttentionSession>,
    );
    final airTraffic = await _airTrafficSessions.restore(
      db,
      backup.airTrafficSessions,
      mode,
      _shouldAdvanceOrdered<AirTrafficSession>,
    );
    final trainDispatcher = await _trainDispatcherSessions.restore(
      db,
      backup.trainDispatcherSessions,
      mode,
      _shouldAdvanceOrdered<TrainDispatcherSession>,
    );
    final kitchenManager = await _kitchenManagerSessions.restore(
      db,
      backup.kitchenManagerSessions,
      mode,
      _shouldAdvanceOrdered<KitchenManagerSession>,
    );
    final dualArithmetic = await _dualArithmeticSessions.restore(
      db,
      backup.dualArithmeticSessions,
      mode,
      _shouldAdvanceOrdered<DualArithmeticSession>,
    );
    final signalManager = await _signalManagerSessions.restore(
      db,
      backup.signalManagerSessions,
      mode,
      _shouldAdvanceOrdered<SignalManagerSession>,
    );
    final memoryReaction = await _memoryReactionSessions.restore(
      db,
      backup.memoryReactionSessions,
      mode,
      _shouldAdvanceOrdered<MemoryReactionSession>,
    );
    final controlCenter = await _controlCenterSessions.restore(
      db,
      backup.controlCenterSessions,
      mode,
      _shouldAdvanceOrdered<ControlCenterSession>,
    );
    final synonymMatch = await _synonymMatchSessions.restore(
      db,
      backup.synonymMatchSessions,
      mode,
      _shouldAdvanceOrdered<SynonymMatchSession>,
    );
    final antonymMatch = await _antonymMatchSessions.restore(
      db,
      backup.antonymMatchSessions,
      mode,
      _shouldAdvanceOrdered<AntonymMatchSession>,
    );
    final wordAssociation = await _wordAssociationSessions.restore(
      db,
      backup.wordAssociationSessions,
      mode,
      _shouldAdvanceOrdered<WordAssociationSession>,
    );
    final sentenceOrder = await _sentenceOrderSessions.restore(
      db,
      backup.sentenceOrderSessions,
      mode,
      _shouldAdvanceOrdered<SentenceOrderSession>,
    );
    final missingWord = await _missingWordSessions.restore(
      db,
      backup.missingWordSessions,
      mode,
      _shouldAdvanceOrdered<MissingWordSession>,
    );
    final readingSprint = await _readingSprintSessions.restore(
      db,
      backup.readingSprintSessions,
      mode,
      _shouldAdvanceOrdered<ReadingSprintSession>,
    );
    final readingComprehension = await _readingComprehensionSessions.restore(
      db,
      backup.readingComprehensionSessions,
      mode,
      _shouldAdvanceOrdered<ReadingComprehensionSession>,
    );
    final vocabularyRecall = await _vocabularyRecallSessions.restore(
      db,
      backup.vocabularyRecallSessions,
      mode,
      _shouldAdvanceOrdered<VocabularyRecallSession>,
    );
    final spellingChallenge = await _spellingChallengeSessions.restore(
      db,
      backup.spellingChallengeSessions,
      mode,
      _shouldAdvanceOrdered<SpellingChallengeSession>,
    );
    final grammarFix = await _grammarFixSessions.restore(
      db,
      backup.grammarFixSessions,
      mode,
      _shouldAdvanceOrdered<GrammarFixSession>,
    );
    final wordCategories = await _wordCategoriesSessions.restore(
      db,
      backup.wordCategoriesSessions,
      mode,
      _shouldAdvanceOrdered<WordCategoriesSession>,
    );
    final verbalAnalogy = await _verbalAnalogySessions.restore(
      db,
      backup.verbalAnalogySessions,
      mode,
      _shouldAdvanceOrdered<VerbalAnalogySession>,
    );
    final contextClues = await _contextCluesSessions.restore(
      db,
      backup.contextCluesSessions,
      mode,
      _shouldAdvanceOrdered<ContextCluesSession>,
    );
    final wordGrid = await _wordGridSessions.restore(
      db,
      backup.wordGridSessions,
      mode,
      _shouldAdvanceOrdered<WordGridSession>,
    );
    final wordGuess = await _wordGuessSessions.restore(
      db,
      backup.wordGuessSessions,
      mode,
      _shouldAdvanceOrdered<WordGuessSession>,
    );
    final fourGroups = await _fourGroupsSessions.restore(
      db,
      backup.fourGroupsSessions,
      mode,
      _shouldAdvanceOrdered<FourGroupsSession>,
    );
    final brevity = await _brevitySessions.restore(
      db,
      backup.brevitySessions,
      mode,
      _shouldAdvanceOrdered<BrevitySession>,
    );
    final wordLadder = await _wordLadderSessions.restore(
      db,
      backup.wordLadderSessions,
      mode,
      _shouldAdvanceOrdered<WordLadderSession>,
    );
    final letterHive = await _letterHiveSessions.restore(
      db,
      backup.letterHiveSessions,
      mode,
      _shouldAdvanceOrdered<LetterHiveSession>,
    );
    final miniCrossword = await _miniCrosswordSessions.restore(
      db,
      backup.miniCrosswordSessions,
      mode,
      _shouldAdvanceOrdered<MiniCrosswordSession>,
    );
    final themeSearch = await _themeSearchSessions.restore(
      db,
      backup.themeSearchSessions,
      mode,
      _shouldAdvanceOrdered<ThemeSearchSession>,
    );
    final nonogram = await _nonogramSessions.restore(
      db,
      backup.nonogramSessions,
      mode,
      _shouldAdvanceOrdered<NonogramSession>,
    );
    final logicMines = await _logicMinesSessions.restore(
      db,
      backup.logicMinesSessions,
      mode,
      _shouldAdvanceOrdered<LogicMinesSession>,
    );
    final takuzu = await _takuzuSessions.restore(
      db,
      backup.takuzuSessions,
      mode,
      _shouldAdvanceOrdered<TakuzuSession>,
    );
    final futoshiki = await _futoshikiSessions.restore(
      db,
      backup.futoshikiSessions,
      mode,
      _shouldAdvanceOrdered<FutoshikiSession>,
    );
    final skyscrapers = await _skyscrapersSessions.restore(
      db,
      backup.skyscrapersSessions,
      mode,
      _shouldAdvanceOrdered<SkyscrapersSession>,
    );
    final akari = await _akariSessions.restore(
      db,
      backup.akariSessions,
      mode,
      _shouldAdvanceOrdered<AkariSession>,
    );
    final kenKen = await _kenKenSessions.restore(
      db,
      backup.kenKenSessions,
      mode,
      _shouldAdvanceOrdered<KenKenSession>,
    );
    final starBattle = await _starBattleSessions.restore(
      db,
      backup.starBattleSessions,
      mode,
      _shouldAdvanceOrdered<StarBattleSession>,
    );
    final mateInOne = await _mateInOneSessions.restore(
      db,
      backup.mateInOneSessions,
      mode,
      _shouldAdvanceOrdered<MateInOneSession>,
    );
    final lightsOut = await _lightsOutSessions.restore(
      db,
      backup.lightsOutSessions,
      mode,
      _shouldAdvanceOrdered<LightsOutSession>,
    );
    final tileMerge = await _tileMergeSessions.restore(
      db,
      backup.tileMergeSessions,
      mode,
      _shouldAdvanceOrdered<TileMergeSession>,
    );
    final dotEstimate = await _dotEstimateSessions.restore(
      db,
      backup.dotEstimateSessions,
      mode,
      _shouldAdvanceOrdered<DotEstimateSession>,
    );
    final moreOrLess = await _moreOrLessSessions.restore(
      db,
      backup.moreOrLessSessions,
      mode,
      _shouldAdvanceOrdered<MoreOrLessSession>,
    );
    final makeTarget = await _makeTargetSessions.restore(
      db,
      backup.makeTargetSessions,
      mode,
      _shouldAdvanceOrdered<MakeTargetSession>,
    );
    final pinballRecall = await _pinballRecallSessions.restore(
      db,
      backup.pinballRecallSessions,
      mode,
      _shouldAdvanceOrdered<PinballRecallSession>,
    );
    final riverWatch = await _riverWatchSessions.restore(
      db,
      backup.riverWatchSessions,
      mode,
      _shouldAdvanceOrdered<RiverWatchSession>,
    );
    final spatialMatch = await _spatialMatchSessions.restore(
      db,
      backup.spatialMatchSessions,
      mode,
      _shouldAdvanceOrdered<SpatialMatchSession>,
    );
    final noRepeat = await _noRepeatSessions.restore(
      db,
      backup.noRepeatSessions,
      mode,
      _shouldAdvanceOrdered<NoRepeatSession>,
    );
    final drumBeat = await _drumBeatSessions.restore(
      db,
      backup.drumBeatSessions,
      mode,
      _shouldAdvanceOrdered<DrumBeatSession>,
    );
    final towerStack = await _towerStackSessions.restore(
      db,
      backup.towerStackSessions,
      mode,
      _shouldAdvanceOrdered<TowerStackSession>,
    );
    final numberLink = await _numberLinkSessions.restore(
      db,
      backup.numberLinkSessions,
      mode,
      _shouldAdvanceOrdered<NumberLinkSession>,
    );
    final flightPath = await _flightPathSessions.restore(
      db,
      backup.flightPathSessions,
      mode,
      _shouldAdvanceOrdered<FlightPathSession>,
    );
    final symbolRecall = await _symbolRecalls.restore(
      db,
      backup.symbolRecallSessions,
      mode,
      _shouldAdvanceOrdered<SymbolRecallSession>,
    );
    final reverseSequence = await _reverseSequences.restore(
      db,
      backup.reverseSequenceSessions,
      mode,
      _shouldAdvanceOrdered<ReverseSequenceSession>,
    );
    final flashMemory = await _flashMemories.restore(
      db,
      backup.flashMemorySessions,
      mode,
      _shouldAdvanceOrdered<FlashMemorySession>,
    );
    final hiddenObjects = await _hiddenObjects.restore(
      db,
      backup.hiddenObjectsSessions,
      mode,
      _shouldAdvanceOrdered<HiddenObjectsSession>,
    );
    final memoryPath = await _memoryPaths.restore(
      db,
      backup.memoryPathSessions,
      mode,
      _shouldAdvanceOrdered<MemoryPathSession>,
    );
    final soundMemory = await _soundMemories.restore(
      db,
      backup.soundMemorySessions,
      mode,
      _shouldAdvanceOrdered<SoundMemorySession>,
    );
    final faceNames = await _faceNames.restore(
      db,
      backup.faceNameSessions,
      mode,
      _shouldAdvanceOrdered<FaceNameSession>,
    );
    final colorRecall = await _colorRecall.restore(
      db,
      backup.colorRecallSessions,
      mode,
      _shouldAdvanceOrdered<ColorRecallSession>,
    );
    final numberRecall = await _numberRecall.restore(
      db,
      backup.numberRecallSessions,
      mode,
      _shouldAdvanceOrdered<NumberRecallSession>,
    );
    final objectRecall = await _objectRecall.restore(
      db,
      backup.objectRecallSessions,
      mode,
      _shouldAdvanceOrdered<ObjectRecallSession>,
    );
    final anagram = await _anagrams.restore(
      db,
      backup.anagramSessions,
      mode,
      _shouldAdvanceOrdered<AnagramSession>,
    );
    final taskSwitching = await _taskSwitches.restore(
      db,
      backup.taskSwitchingSessions,
      mode,
      _shouldAdvanceOrdered<TaskSwitchingSession>,
    );
    final shapeSequence = await _shapeSequences.restore(
      db,
      backup.shapeSequenceSessions,
      mode,
      _shouldAdvanceOrdered<ShapeSequenceSession>,
    );
    final hanoi = await _hanoiSessions.restore(
      db,
      backup.hanoiSessions,
      mode,
      _shouldAdvanceOrdered<HanoiSession>,
    );
    final quickMatch = await _quickMatches.restore(
      db,
      backup.quickMatchSessions,
      mode,
      _shouldAdvanceOrdered<QuickMatchSession>,
    );
    final cubes = await _cubeCountingSessions.restore(
      db,
      backup.cubeCountingSessions,
      mode,
      _shouldAdvanceOrdered<CubeCountingSession>,
    );
    final products = await _multiplications.restore(
      db,
      backup.multiplicationSessions,
      mode,
      _shouldAdvanceOrdered<MultiplicationSession>,
    );
    final subtraction = await _subtractions.restore(
      db,
      backup.subtractionSessions,
      mode,
      _shouldAdvanceOrdered<SubtractionSession>,
    );
    final visuals = await _visualSearches.restore(
      db,
      backup.visualSearchSessions,
      mode,
      _shouldAdvanceOrdered<VisualSearchSession>,
    );
    final target = await _focusTargets.restore(
      db,
      backup.focusTargetSessions,
      mode,
      _shouldAdvanceOrdered<FocusTargetSession>,
    );
    final sudoku = await _sudokuSessions.restore(
      db,
      backup.sudokuSessions,
      mode,
      _shouldAdvanceOrdered<SudokuSession>,
    );
    final oddOneOut = await _oddOneOuts.restore(
      db,
      backup.oddOneOutSessions,
      mode,
      _shouldAdvanceOrdered<OddOneOutSession>,
    );
    final numberSequence = await _numberSequences.restore(
      db,
      backup.numberSequenceSessions,
      mode,
      _shouldAdvanceOrdered<NumberSequenceSession>,
    );
    final cards = await _cardMatches.restore(
      db,
      backup.cardMatchSessions,
      mode,
      _shouldAdvanceOrdered<CardMatchSession>,
    );
    final sequence = await _sequenceSessions.restore(
      db,
      backup.sequenceSessions,
      mode,
      _shouldAdvanceOrdered<SequenceSession>,
    );
    final pattern = await _patternSessions.restore(
      db,
      backup.patternSessions,
      mode,
      _shouldAdvanceOrdered<PatternSession>,
    );
    final dual = await _dualSessions.restore(
      db,
      backup.dualSessions,
      mode,
      _shouldAdvanceOrdered<DualSession>,
    );
    final assessment = await _additionAssessments.restore(
      db,
      backup.additionAssessments,
      mode,
      _shouldAdvanceOrdered<AdditionSession>,
    );
    if (backup.garden case final garden?) {
      await _restoreGarden(db, garden, mode);
    }
    if (backup.progression case final progression?) {
      await _restoreProgression(db, progression, mode);
    }
    if (backup.appState case final appState?) {
      await _restoreAppState(db, appState, mode);
    }
    await _creditOlderCompletions(db);
    await _reconcileDailyActivities(db);
    if (backup.progression != null) await _detachUnavailableDailyLinks(db);
    final reports = [
      memory,
      logic,
      color,
      addition,
      rotation,
      reaction,
      words,
      water,
      pattern,
      sequence,
      cards,
      numberSequence,
      oddOneOut,
      sudoku,
      target,
      visuals,
      subtraction,
      products,
      cubes,
      quickMatch,
      hanoi,
      shapeSequence,
      taskSwitching,
      anagram,
      objectRecall,
      numberRecall,
      colorRecall,
      faceNames,
      soundMemory,
      memoryPath,
      hiddenObjects,
      flashMemory,
      reverseSequence,
      symbolRecall,
      storyRecall,
      wordRecall,
      dualMemory,
      visualSnapshot,
      locationRecall,
      memoryMatrix,
      nBack,
      symbolSequence,
      truthLies,
      constraintPuzzle,
      codeBreaker,
      balanceLogic,
      orderPuzzle,
      deductionCards,
      booleanChallenge,
      logicGates,
      setTheory,
      shapeDeduction,
      riverCrossing,
      knightsTour,
      dominoLogic,
      ruleDiscovery,
      detectiveLogic,
      movingTarget,
      differenceHunt,
      symbolScanner,
      focusShift,
      targetCounting,
      ignoreNoise,
      selectiveAttention,
      signalWatch,
      trailConnect,
      peripheralFocus,
      visualFilter,
      attentionSwitch,
      divisionMaster,
      numberBalance,
      equationBuilder,
      missingNumber,
      mathSprint,
      fractionMatch,
      percentageChallenge,
      estimation,
      numberTower,
      mentalArithmetic,
      numberSorting,
      targetNumber,
      primeHunter,
      mathMatrix,
      ratioPuzzle,
      arithmeticPath,
      financialMath,
      mirrorImage,
      paperFolding,
      tangram,
      shapeAssembly,
      perspectiveMatch,
      threeDRotation,
      shadowMatch,
      blockConstruction,
      mazeNavigation,
      objectOrientation,
      spatialGrid,
      shapeTransformation,
      isometricBuilder,
      colorRush,
      rapidSorting,
      symbolSprint,
      flashCompare,
      speedDecision,
      numberRush,
      directionRush,
      reflexSwitch,
      colorPattern,
      rhythmPattern,
      symmetry,
      patternCompletion,
      mosaicMatch,
      fractalPattern,
      tilePattern,
      visualAnalogy,
      gridTransformation,
      hiddenRule,
      patternSorting,
      sequenceEvolution,
      multiAttribute,
      pipeConnect,
      flowNetwork,
      sokoban,
      unblock,
      resourcePlanner,
      routeOptimizer,
      bridgeBuilder,
      circuitPuzzle,
      slidingPuzzle,
      trafficControl,
      gearPuzzle,
      chainReaction,
      limitedMoves,
      splitAttention,
      airTraffic,
      trainDispatcher,
      kitchenManager,
      dualArithmetic,
      signalManager,
      memoryReaction,
      controlCenter,
      synonymMatch,
      antonymMatch,
      wordAssociation,
      sentenceOrder,
      missingWord,
      readingSprint,
      readingComprehension,
      vocabularyRecall,
      spellingChallenge,
      grammarFix,
      wordCategories,
      verbalAnalogy,
      contextClues,
      wordGrid,
      wordGuess,
      fourGroups,
      brevity,
      wordLadder,
      letterHive,
      miniCrossword,
      themeSearch,
      nonogram,
      logicMines,
      takuzu,
      futoshiki,
      skyscrapers,
      akari,
      kenKen,
      starBattle,
      mateInOne,
      lightsOut,
      tileMerge,
      dotEstimate,
      moreOrLess,
      makeTarget,
      pinballRecall,
      riverWatch,
      spatialMatch,
      noRepeat,
      drumBeat,
      towerStack,
      numberLink,
      flightPath,
      dual,
      assessment,
    ];
    return (
      added: reports.fold(0, (sum, report) => sum + report.added),
      updated: reports.fold(0, (sum, report) => sum + report.updated),
      keptLocalActive: reports.any((report) => report.keptLocalActive),
    );
  });

  static Future<RestoreReport> _restoreMemory(
    _SessionDatabase db,
    ProgressBackup backup,
    RestoreMode mode,
  ) async {
    if (mode == RestoreMode.replace) {
      await db.customStatement('DELETE FROM memory_sessions');
      await _writeBackupEntries(db, backup.entries);
      return (added: backup.entries.length, updated: 0, keptLocalActive: false);
    }

    final rows = await db
        .customSelect(
          '''
          SELECT * FROM memory_sessions WHERE completed_ms IS NULL
            OR id IN (SELECT value FROM json_each(?))
          ''',
          variables: [
            Variable<String>(
              jsonEncode(
                backup.entries.map((entry) => entry.session.id).toList(),
              ),
            ),
          ],
        )
        .get();
    final existing = <String, ProgressEntry>{};
    String? activeId;
    for (final row in rows) {
      final entry = _backupEntry(row);
      existing[entry.session.id] = entry;
      if (entry.completedMs == null) activeId = entry.session.id;
    }

    var added = 0;
    var updated = 0;
    var keptLocalActive = false;
    final writes = <ProgressEntry>[];
    // Complete any matching local checkpoint before adding an imported one.
    final active = backup.active;
    for (final entry in [
      ...backup.entries.where((entry) => entry.completedMs != null),
      ?active,
    ]) {
      final incoming = entry.session;
      final local = existing[incoming.id];
      if (local != null) {
        final stored = local.session;
        if (!_compatible(stored, incoming)) throw const BackupConflict();
        if (stored.completedRounds > incoming.completedRounds) continue;
        if (stored.completedRounds == incoming.completedRounds) {
          final incomingTime = incoming.activeMs;
          if (incomingTime == null || incomingTime <= (stored.activeMs ?? -1)) {
            continue;
          }
          writes.add((session: incoming, completedMs: local.completedMs));
          updated++;
          continue;
        }
        if (incoming.isComplete && activeId == incoming.id) activeId = null;
        updated++;
      } else {
        if (!incoming.isComplete && activeId != null) {
          keptLocalActive = true;
          continue;
        }
        added++;
      }
      writes.add(entry);
    }

    await _writeBackupEntries(db, writes);
    return (added: added, updated: updated, keptLocalActive: keptLocalActive);
  }

  static bool _compatible(MemorySession a, MemorySession b) {
    if (a.seed != b.seed || a.tier != b.tier || a.selfPaced != b.selfPaced) {
      return false;
    }
    final shorter = a.completedRounds <= b.completedRounds ? a : b;
    final longer = identical(shorter, a) ? b : a;
    return _encodeRounds(shorter.rounds) ==
        _encodeRounds(longer.rounds.take(shorter.completedRounds));
  }

  static Future<void> _writeBackupEntries(
    _SessionDatabase db,
    Iterable<ProgressEntry> entries,
  ) => db.batch((batch) {
    for (final entry in entries) {
      final session = entry.session;
      batch.customStatement(
        '''
        INSERT INTO memory_sessions
          (id, seed, generator_version, score_version, tier, self_paced, rounds, round_count, completed_ms, active_ms)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
        ON CONFLICT(id) DO UPDATE SET rounds = excluded.rounds,
          round_count = excluded.round_count, completed_ms = excluded.completed_ms,
          active_ms = excluded.active_ms
        ''',
        [
          session.id,
          session.seed,
          MemoryBoard.generatorVersion,
          MemoryRoundResult.scoreVersion,
          session.tier.name,
          session.selfPaced ? 1 : 0,
          _encodeRounds(session.rounds),
          session.completedRounds,
          entry.completedMs,
          session.activeMs,
        ],
      );
    }
  });

  static ProgressEntry _backupEntry(QueryRow row) => (
    session: _decodeRow(row),
    completedMs: row.readNullable<int>('completed_ms'),
  );

  @override
  Future<MemorySession> start({
    required int seed,
    required MemoryTier tier,
    required bool selfPaced,
    bool measureActiveTime = false,
  }) => _transaction((db) async {
    await db.customInsert(
      '''
      INSERT INTO memory_sessions
        (id, seed, generator_version, score_version, tier, self_paced, rounds, round_count, active_ms)
      VALUES (lower(hex(randomblob(16))), ?, ?, ?, ?, ?, '[]', 0, ?)
      ON CONFLICT DO NOTHING
      ''',
      variables: [
        Variable<int>(seed),
        const Variable<int>(MemoryBoard.generatorVersion),
        const Variable<int>(MemoryRoundResult.scoreVersion),
        Variable<String>(tier.name),
        Variable<int>(selfPaced ? 1 : 0),
        Variable<int>(measureActiveTime ? 0 : null),
      ],
    );
    return (await active())!;
  });

  @override
  Future<MemorySession> saveAnswer(
    MemorySession session,
    Set<int> answer, {
    int? activeMs,
  }) {
    if (session.isComplete) throw StateError('The session is complete.');
    if (activeMs != null) _checkActiveTime(session, activeMs);
    final next = MemorySession(
      id: session.id,
      seed: session.seed,
      tier: session.tier,
      selfPaced: session.selfPaced,
      rounds: [...session.rounds, answer],
      activeMs: activeMs ?? session.activeMs,
    );
    final previousRounds = _encodeRounds(session.rounds);
    final nextRounds = _encodeRounds(next.rounds);

    return _transaction((db) async {
      final completedMs = next.isComplete
          ? DateTime.now().millisecondsSinceEpoch
          : null;
      final updated = await db.customUpdate(
        '''
        UPDATE memory_sessions
           SET rounds = ?, round_count = ?, completed_ms = ?, active_ms = ?
         WHERE id = ? AND round_count = ? AND rounds = ? AND seed = ? AND tier = ?
           AND self_paced = ? AND generator_version = ? AND score_version = ?
           AND completed_ms IS NULL AND active_ms IS ?
        ''',
        variables: [
          Variable<String>(nextRounds),
          Variable<int>(next.completedRounds),
          Variable<int>(completedMs),
          Variable<int>(next.activeMs),
          Variable<String>(session.id),
          Variable<int>(session.completedRounds),
          Variable<String>(previousRounds),
          Variable<int>(session.seed),
          Variable<String>(session.tier.name),
          Variable<int>(session.selfPaced ? 1 : 0),
          const Variable<int>(MemoryBoard.generatorVersion),
          const Variable<int>(MemoryRoundResult.scoreVersion),
          Variable<int>(session.activeMs),
        ],
      );
      if (updated == 1) {
        if (completedMs != null) {
          await _creditCompletion(
            db,
            MemorySession.gameId,
            next.id,
            completedMs,
          );
        }
        return next;
      }

      final saved = await _byId(session.id);
      // A lost acknowledgement can cause the exact same answer to be retried.
      if (saved != null &&
          saved.seed == next.seed &&
          saved.tier == next.tier &&
          saved.selfPaced == next.selfPaced &&
          _encodeRounds(saved.rounds) == nextRounds) {
        return saved;
      }
      throw const MemorySessionConflict();
    });
  }

  static void _checkActiveTime(MemorySession session, int activeMs) {
    final base = session.activeMs;
    if (base == null) throw StateError('Session time is unavailable.');
    RangeError.checkValueInInterval(
      activeMs,
      base,
      ActiveTrainingClock.maxMilliseconds,
      'activeMs',
    );
  }

  @override
  Future<MemorySession> saveActiveTime(MemorySession session, int activeMs) {
    if (session.isComplete) throw StateError('The session is complete.');
    _checkActiveTime(session, activeMs);
    return _transaction((db) async {
      await db.customUpdate(
        '''
        UPDATE memory_sessions SET active_ms = ?
        WHERE id = ? AND active_ms IS ? AND rounds = ? AND completed_ms IS NULL
        ''',
        variables: [
          Variable<int>(activeMs),
          Variable<String>(session.id),
          Variable<int>(session.activeMs),
          Variable<String>(_encodeRounds(session.rounds)),
        ],
      );
      final saved = await _byId(session.id);
      if (saved != null &&
          saved.activeMs == activeMs &&
          saved.completedRounds == session.completedRounds &&
          _compatible(saved, session)) {
        return saved;
      }
      throw const MemorySessionConflict();
    });
  }

  @override
  Future<void> discard(MemorySession session) => _transaction((db) async {
    final removed = await db.customUpdate(
      '''
      DELETE FROM memory_sessions WHERE id = ? AND round_count = ?
        AND rounds = ? AND completed_ms IS NULL
      ''',
      variables: [
        Variable<String>(session.id),
        Variable<int>(session.completedRounds),
        Variable<String>(_encodeRounds(session.rounds)),
      ],
      updateKind: UpdateKind.delete,
    );
    if (removed == 0 && await _byId(session.id) != null) {
      throw const MemorySessionConflict();
    }
  });

  Future<MemorySession?> _byId(String id) =>
      _read('WHERE id = ?', [Variable<String>(id)]);

  Future<MemorySession?> _read(
    String where, [
    List<Variable> variables = const [],
  ]) async {
    final db = await _connect();
    final row = await db
        .customSelect(
          'SELECT * FROM memory_sessions $where',
          variables: variables,
        )
        .getSingleOrNull();
    return row == null ? null : _decodeRow(row);
  }

  static String _encodeRounds(Iterable<Set<int>> rounds) =>
      jsonEncode([for (final answer in rounds) (answer.toList()..sort())]);

  static MemorySession _decodeRow(QueryRow row) {
    final roundCount = row.read<int>('round_count');
    final encoded = row.read<String>('rounds');
    if (encoded.length > 512) {
      throw const FormatException('Unsupported Memory Grid checkpoint.');
    }
    final decoded = jsonDecode(encoded);
    if (decoded is! List || decoded.length != roundCount) {
      throw const FormatException('Invalid saved round count.');
    }
    return MemorySession.decode(
      id: row.read<String>('id'),
      seed: row.read<int>('seed'),
      tier: row.read<String>('tier'),
      selfPaced: row.read<int>('self_paced') == 1,
      generatorVersion: row.read<int>('generator_version'),
      scoreVersion: row.read<int>('score_version'),
      rounds: decoded,
      activeMs: row.readNullable<int>('active_ms'),
    );
  }
}

final class _SessionDatabase extends GeneratedDatabase {
  _SessionDatabase(super.executor);

  @override
  int get schemaVersion => 17;

  static const _activeTimeColumn =
      'active_ms INTEGER CHECK (active_ms BETWEEN 0 AND ${ActiveTrainingClock.maxMilliseconds})';

  static const _createCompletionIndex = '''
    CREATE INDEX memory_completed_by_time ON memory_sessions (completed_ms DESC, sequence DESC)
    WHERE completed_ms IS NOT NULL
  ''';

  @override
  Iterable<TableInfo<Table, dynamic>> get allTables => const [];

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (_) => transaction(() async {
      await customStatement('''
        CREATE TABLE memory_sessions (
          sequence INTEGER PRIMARY KEY,
          id TEXT UNIQUE NOT NULL,
          seed INTEGER NOT NULL CHECK (seed BETWEEN 1 AND ${MemoryBoard.maxSeed}),
          generator_version INTEGER NOT NULL,
          score_version INTEGER NOT NULL,
          tier TEXT NOT NULL,
          self_paced INTEGER NOT NULL CHECK (self_paced IN (0, 1)),
          rounds TEXT NOT NULL CHECK (length(rounds) <= 512 AND json_valid(rounds)),
          round_count INTEGER NOT NULL CHECK (round_count BETWEEN 0 AND ${MemoryRun.roundCount}),
          completed_ms INTEGER,
          $_activeTimeColumn,
          CHECK ((round_count = ${MemoryRun.roundCount}) = (completed_ms IS NOT NULL))
        ) STRICT
      ''');
      await customStatement('''
        CREATE UNIQUE INDEX memory_one_active ON memory_sessions ((1))
        WHERE completed_ms IS NULL
      ''');
      await customStatement(_createCompletionIndex);
      await _createReferenceSessions();
      await _createReferenceSessions(_ReferenceScope.additionAssessment);
      await _createGlobalHistoryIndex();
      await _createSettings();
      await _createGarden();
      await _createTrainingRewards();
      await _createDailyTraining();
      await _createHistoryExportRevision();
      await _createModeRuns();
      await _createAppState();
    }),
    onUpgrade: (_, from, to) => transaction(() async {
      if (from < 1 || from >= 17 || to != 17) {
        throw StateError('Unsupported progress database schema.');
      }
      if (from == 1) {
        await customStatement('DROP INDEX memory_completed_by_sequence');
        await customStatement(_createCompletionIndex);
      }
      if (from < 3) await _createReferenceSessions();
      if (from < 6) await _createGlobalHistoryIndex();
      if (from < 4) {
        await _createSettings();
      } else if (from == 4) {
        await customStatement(
          'ALTER TABLE app_settings ADD COLUMN sound_effects INTEGER NOT NULL '
          'DEFAULT 0 CHECK (sound_effects IN (0, 1))',
        );
      }
      if (from >= 4 && from < 10) {
        await customStatement(
          'ALTER TABLE app_settings ADD COLUMN high_contrast INTEGER NOT NULL '
          'DEFAULT 0 CHECK (high_contrast IN (0, 1))',
        );
      }
      if (from >= 4 && from < 11) {
        for (final column in [
          _trainingSetupSeenColumn,
          _trainingGoalColumn,
          _trainingDurationColumn,
        ]) {
          await customStatement('ALTER TABLE app_settings ADD COLUMN $column');
        }
      }
      if (from < 7) await _createGarden();
      if (from < 8) {
        await _createTrainingRewards();
        await _creditOlderCompletions(this);
      }
      if (from < 9) await _createDailyTraining();
      if (from < 12) {
        await _createReferenceSessions(_ReferenceScope.additionAssessment);
      }
      if (from < 13) {
        await customStatement(
          'ALTER TABLE memory_sessions ADD COLUMN $_activeTimeColumn',
        );
      }
      await _createHistoryExportRevision();
      if (from < 15) await _createModeRuns();
      if (from < 16) await _createAppState();
      if (from >= 4 && from < 17) await _widenSettingsLanguages();
    }),
  );

  /// Small app-level records such as the cached premium entitlement.
  Future<void> _createAppState() => customStatement('''
    CREATE TABLE IF NOT EXISTS app_state (
      key TEXT PRIMARY KEY,
      value TEXT NOT NULL CHECK (length(value) <= 1024 AND json_valid(value))
    ) STRICT
  ''');

  /// One saved run per seeded mode (Local Duel, the training lists and
  /// Endless) so a closed app can resume it; results stay in sessions.
  Future<void> _createModeRuns() => customStatement('''
    CREATE TABLE IF NOT EXISTS mode_runs (
      mode TEXT PRIMARY KEY,
      state TEXT NOT NULL CHECK (length(state) <= 1024 AND json_valid(state)),
      updated_ms INTEGER NOT NULL
    ) STRICT
  ''');

  Future<void> _createHistoryExportRevision() async {
    await customStatement('''
      CREATE TABLE IF NOT EXISTS history_export_revision (
        id INTEGER PRIMARY KEY CHECK (id = 1),
        revision INTEGER NOT NULL DEFAULT 0
      ) STRICT
    ''');
    await customStatement(
      'INSERT OR IGNORE INTO history_export_revision (id) VALUES (1)',
    );
    for (final table in ['memory_sessions', 'reference_sessions']) {
      for (final (event, condition) in [
        ('INSERT', 'NEW.completed_ms IS NOT NULL'),
        (
          'UPDATE',
          'OLD.completed_ms IS NOT NULL OR NEW.completed_ms IS NOT NULL',
        ),
        ('DELETE', 'OLD.completed_ms IS NOT NULL'),
      ]) {
        await customStatement('''
          CREATE TRIGGER IF NOT EXISTS ${table}_history_export_$event AFTER $event ON $table
          WHEN $condition BEGIN
            UPDATE history_export_revision SET revision = revision + 1 WHERE id = 1;
          END
        ''');
      }
    }
  }

  Future<void> _createDailyTraining() => customStatement('''
    CREATE TABLE daily_training (
      day INTEGER NOT NULL CHECK (day BETWEEN 0 AND 2932896),
      position INTEGER NOT NULL CHECK (position BETWEEN 0 AND ${DailyTrainingPlan.activityCount - 1}),
      version INTEGER NOT NULL CHECK (version = ${DailyTrainingPlan.version}),
      game TEXT NOT NULL,
      seed INTEGER NOT NULL CHECK (seed BETWEEN 1 AND 1000000000),
      revision INTEGER NOT NULL CHECK (revision BETWEEN 0 AND 2147483647),
      state TEXT NOT NULL CHECK (state IN ('ready', 'started', 'completed', 'skipped')),
      session_id TEXT CHECK (session_id IS NULL OR length(session_id) = 32),
      CHECK ((state IN ('started', 'completed')) = (session_id IS NOT NULL)),
      PRIMARY KEY (day, position),
      UNIQUE (day, game),
      UNIQUE (game, session_id)
    ) STRICT
  ''');

  Future<void> _createTrainingRewards() async {
    await customStatement('''
      CREATE TABLE training_rewards (
        game TEXT NOT NULL,
        session_id TEXT NOT NULL,
        completed_ms INTEGER NOT NULL CHECK (completed_ms BETWEEN 0 AND 253402300799999),
        day INTEGER NOT NULL CHECK (day = completed_ms / $_millisecondsPerDay),
        points INTEGER NOT NULL CHECK (points IN (0, $_rewardPerSession)),
        PRIMARY KEY (game, session_id)
      ) STRICT
    ''');
    await customStatement(
      'CREATE INDEX training_rewards_by_day ON training_rewards (day)',
    );
  }

  Future<void> _createGarden() => customStatement('''
    CREATE TABLE garden_state (
      id INTEGER PRIMARY KEY CHECK (id = 1),
      revision INTEGER NOT NULL DEFAULT 0 CHECK (revision BETWEEN 0 AND 2147483647),
      skills INTEGER NOT NULL DEFAULT 0 CHECK (skills BETWEEN 0 AND 10),
      snapshot TEXT NOT NULL DEFAULT '[]' CHECK (length(snapshot) <= 512 AND json_valid(snapshot)),
      previous TEXT CHECK (length(previous) <= 512 AND json_valid(previous))
    ) STRICT
  ''');

  Future<void> _createGlobalHistoryIndex() => customStatement('''
    CREATE INDEX reference_history_by_time
    ON reference_sessions (completed_ms DESC, sequence DESC)
    WHERE completed_ms IS NOT NULL
  ''');

  static const _trainingSetupSeenColumn =
      'training_setup_seen INTEGER NOT NULL DEFAULT 0 '
      'CHECK (training_setup_seen IN (0, 1))';
  static const _trainingGoalColumn =
      "training_goal TEXT NOT NULL DEFAULT 'none' "
      "CHECK (training_goal IN ('none', 'memory', 'attention', 'logic', 'language'))";
  static const _trainingDurationColumn =
      "training_duration TEXT NOT NULL DEFAULT 'none' "
      "CHECK (training_duration IN ('none', 'brief', 'regular', 'extended'))";

  static final _languageNames = AppLanguage.values
      .map((l) => "'${l.name}'")
      .join(', ');

  /// Schema 17: every interface language may be saved (the table was
  /// created with only system, English and Vietnamese allowed).
  Future<void> _widenSettingsLanguages() async {
    await customStatement(
      'ALTER TABLE app_settings RENAME TO app_settings_old',
    );
    await _createSettings();
    await customStatement('''
      INSERT INTO app_settings (id, language, appearance, reduce_motion,
        sound_effects, high_contrast, text_size, training_setup_seen,
        training_goal, training_duration)
      SELECT id, language, appearance, reduce_motion, sound_effects,
        high_contrast, text_size, training_setup_seen, training_goal,
        training_duration FROM app_settings_old
    ''');
    await customStatement('DROP TABLE app_settings_old');
  }

  Future<void> _createSettings() => customStatement('''
    CREATE TABLE app_settings (
      id INTEGER PRIMARY KEY CHECK (id = 1),
      language TEXT NOT NULL DEFAULT 'system'
        CHECK (language IN ($_languageNames)),
      appearance TEXT NOT NULL DEFAULT 'system'
        CHECK (appearance IN ('system', 'light', 'dark')),
      reduce_motion INTEGER NOT NULL DEFAULT 0 CHECK (reduce_motion IN (0, 1)),
      sound_effects INTEGER NOT NULL DEFAULT 0 CHECK (sound_effects IN (0, 1)),
      high_contrast INTEGER NOT NULL DEFAULT 0 CHECK (high_contrast IN (0, 1)),
      text_size TEXT NOT NULL DEFAULT 'system'
        CHECK (text_size IN ('system', 'comfortable', 'large')),
      $_trainingSetupSeenColumn,
      $_trainingGoalColumn,
      $_trainingDurationColumn
    ) STRICT
  ''');

  Future<void> _createReferenceSessions([
    _ReferenceScope scope = _ReferenceScope.training,
  ]) async {
    final table = scope.table;
    final index = scope.indexPrefix;
    await customStatement('''
      CREATE TABLE $table (
        sequence INTEGER PRIMARY KEY,
        id TEXT NOT NULL,
        game TEXT NOT NULL,
        revision INTEGER NOT NULL CHECK (revision BETWEEN 0 AND 2147483647),
        snapshot TEXT NOT NULL CHECK (length(snapshot) <= 4096 AND json_valid(snapshot)),
        completed_ms INTEGER,
        UNIQUE (game, id)
      ) STRICT
    ''');
    await customStatement('''
      CREATE UNIQUE INDEX ${index}_one_active ON $table (game)
      WHERE completed_ms IS NULL
    ''');
    await customStatement('''
      CREATE INDEX ${index}_completed_by_time
      ON $table (game, completed_ms DESC, sequence DESC)
      WHERE completed_ms IS NOT NULL
    ''');
  }
}
