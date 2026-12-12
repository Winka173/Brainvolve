import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../core/audio/feedback_audio.dart';
import '../core/design/cognivia_theme.dart';
import '../core/design/game_icons.dart';
import '../core/storage/app_settings.dart';
import '../core/storage/backup_files.dart';
import '../core/storage/game_history.dart';
import '../core/storage/progress_backup.dart';
import '../features/backup/progress_backup_screen.dart';
import '../features/library/game_library_screen.dart';
import '../features/insights/history_screen.dart';
import '../features/journey/journey_screen.dart';
import '../features/journey/training_progress.dart';
import '../features/challenge/daily_challenge.dart';
import '../features/challenge/daily_challenge_screen.dart';
import '../features/garden/garden_screen.dart';
import '../features/modes/campaign_screen.dart';
import '../features/modes/endless_screen.dart';
import '../features/modes/local_duel_screen.dart';
import '../features/modes/modes_screen.dart';
import '../features/modes/playlist_screen.dart';
import '../features/modes/pace_mode_screen.dart';
import '../features/modes/personal_best_screen.dart';
import '../features/garden/garden_store.dart';
import '../features/settings/settings_controller.dart';
import '../features/settings/settings_screen.dart';
import '../features/training/training_reminder.dart';
import '../features/training/training_reminder_screen.dart';
import '../features/training/training_setup_screen.dart';
import '../features/training/daily_training.dart';
import '../features/training/daily_training_screen.dart';
import '../games/attention/color_conflict_rules.dart';
import '../games/attention/color_conflict_screen.dart';
import '../games/attention/color_conflict_session.dart';
import '../games/attention/focus_target_rules.dart';
import '../games/attention/focus_target_screen.dart';
import '../games/attention/visual_search_rules.dart';
import '../games/attention/visual_search_screen.dart';
import '../games/framework/expansion_game_store.dart';
import '../games/framework/game_definition.dart';
import '../games/language/word_builder_rules.dart';
import '../games/language/anagram_rules.dart';
import '../games/language/anagram_screen.dart';
import '../games/language/word_builder_screen.dart';
import '../games/language/word_builder_session.dart';
import '../games/logic/logic_grid_rules.dart';
import '../games/logic/logic_grid_screen.dart';
import '../games/logic/logic_session.dart';
import '../games/logic/mini_sudoku_rules.dart';
import '../games/logic/mini_sudoku_screen.dart';
import '../games/logic/number_sequence_rules.dart';
import '../games/logic/number_sequence_screen.dart';
import '../games/logic/odd_one_out_rules.dart';
import '../games/logic/odd_one_out_screen.dart';
import '../games/math/quick_addition_rules.dart';
import '../games/math/multiplication_rush_rules.dart';
import '../games/math/multiplication_rush_screen.dart';
import '../games/math/quick_addition_screen.dart';
import '../games/math/quick_addition_session.dart';
import '../games/math/quick_subtraction_rules.dart';
import '../games/math/quick_subtraction_screen.dart';
import '../games/memory/card_match_rules.dart';
import '../games/memory/card_match_screen.dart';
import '../games/memory/memory_grid_screen.dart';
import '../games/memory/memory_session_store.dart';
import '../games/memory/sequence_recall_rules.dart';
import '../games/memory/sequence_recall_screen.dart';
import '../games/multitasking/dual_task_rules.dart';
import '../games/multitasking/dual_task_screen.dart';
import '../games/multitasking/dual_task_session.dart';
import '../games/multitasking/task_switching_rules.dart';
import '../games/multitasking/task_switching_screen.dart';
import '../games/patterns/pattern_matrix_rules.dart';
import '../games/patterns/pattern_matrix_screen.dart';
import '../games/patterns/pattern_matrix_session.dart';
import '../games/patterns/shape_sequence_rules.dart';
import '../games/patterns/shape_sequence_screen.dart';
import '../games/problem_solving/tower_hanoi_rules.dart';
import '../games/problem_solving/tower_hanoi_screen.dart';
import '../games/problem_solving/water_sort_rules.dart';
import '../games/problem_solving/water_sort_screen.dart';
import '../games/problem_solving/water_sort_session.dart';
import '../games/spatial/cube_counting_rules.dart';
import '../games/spatial/cube_counting_screen.dart';
import '../games/spatial/mental_rotation_rules.dart';
import '../games/spatial/mental_rotation_screen.dart';
import '../games/spatial/mental_rotation_session.dart';
import '../games/speed/quick_match_rules.dart';
import '../games/speed/quick_match_screen.dart';
import '../games/speed/reaction_tap_rules.dart';
import '../games/speed/reaction_tap_screen.dart';
import '../games/speed/reaction_tap_session.dart';
import '../l10n/game_copy.dart';
import '../l10n/generated/app_localizations.dart';
import 'primary_navigation.dart';

class CogniviaApp extends StatefulWidget {
  const CogniviaApp({
    super.key,
    required this.sessionStore,
    required this.logicStore,
    required this.colorStore,
    required this.additionStore,
    required this.additionAssessmentStore,
    required this.rotationStore,
    required this.reactionStore,
    required this.wordStore,
    required this.waterStore,
    required this.patternStore,
    required this.expansionStore,
    required this.dualStore,
    required this.settingsStore,
    required this.historyStore,
    required this.gardenStore,
    required this.trainingProgressStore,
    required this.dailyTrainingStore,
    this.dailyChallengeStore,
    required this.backupStore,
    required this.backupFiles,
  });

  final MemorySessionStore sessionStore;
  final LogicSessionStore logicStore;
  final ColorSessionStore colorStore;
  final AdditionSessionStore additionStore;
  final AdditionSessionStore additionAssessmentStore;
  final RotationSessionStore rotationStore;
  final ReactionSessionStore reactionStore;
  final WordSessionStore wordStore;
  final WaterSessionStore waterStore;
  final PatternSessionStore patternStore;
  final ExpansionGameStore expansionStore;
  final DualSessionStore dualStore;
  final AppSettingsStore settingsStore;
  final GameHistoryStore historyStore;
  final GardenStore gardenStore;
  final TrainingProgressStore trainingProgressStore;
  final DailyTrainingStore dailyTrainingStore;

  /// Enables Daily Challenge on the home screen when provided.
  final DailyChallengeStore? dailyChallengeStore;
  final ProgressBackupStore backupStore;
  final BackupFiles backupFiles;

  @override
  State<CogniviaApp> createState() => _CogniviaAppState();
}

class _CogniviaAppState extends State<CogniviaApp> {
  late SettingsController _settings;
  late final AppLifecycleListener _audioLifecycle;

  @override
  void initState() {
    super.initState();
    _audioLifecycle = AppLifecycleListener(
      onInactive: FeedbackAudio.stop,
      onHide: FeedbackAudio.stop,
    );
    _openSettingsStore();
  }

  @override
  void didUpdateWidget(CogniviaApp oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.settingsStore != widget.settingsStore) {
      _settings.dispose();
      _openSettingsStore();
    }
  }

  void _openSettingsStore() {
    _settings = SettingsController(widget.settingsStore);
    unawaited(_settings.load());
  }

  @override
  void dispose() {
    _settings.dispose();
    _audioLifecycle.dispose();
    unawaited(FeedbackAudio.stop());
    super.dispose();
  }

  void _openGarden(BuildContext context) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => GardenScreen(store: widget.gardenStore),
    ),
  );

  void _openBackup(BuildContext context) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => ProgressBackupScreen(
        store: widget.backupStore,
        files: widget.backupFiles,
      ),
    ),
  );

  void _push(BuildContext context, Widget screen) => Navigator.of(
    context,
  ).push(MaterialPageRoute<void>(builder: (_) => screen));

  void _openModes(BuildContext context) {
    final seeded = widget.dailyChallengeStore;
    _push(
      context,
      ModesScreen(
        entries: (copy) => [
          if (seeded != null)
            for (final (mode, title, subtitle, icon) in [
              (
                GameMode.quickTraining,
                copy.quickTrainingTitle,
                copy.quickTrainingSummary,
                Icons.bolt_outlined,
              ),
              (
                GameMode.deepTraining,
                copy.deepTrainingTitle,
                copy.deepTrainingSummary,
                Icons.self_improvement_outlined,
              ),
              (
                GameMode.brainMarathon,
                copy.marathonTitle,
                copy.marathonSummary,
                Icons.directions_run_outlined,
              ),
            ])
              (
                title: title,
                subtitle: subtitle,
                icon: icon,
                open: (context) => _push(
                  context,
                  PlaylistScreen(
                    mode: mode,
                    store: seeded,
                    openGame: _screenForGame,
                  ),
                ),
              ),
          if (seeded != null)
            (
              title: copy.endlessTitle,
              subtitle: copy.endlessSummary,
              icon: Icons.all_inclusive_rounded,
              open: (context) => _push(
                context,
                EndlessSetupScreen(store: seeded, openGame: _screenForGame),
              ),
            ),
          (
            title: copy.zenTitle,
            subtitle: copy.zenSummary,
            icon: Icons.spa_outlined,
            open: (context) => _push(
              context,
              PaceModeScreen(mode: GameMode.zen, openGame: _screenForGame),
            ),
          ),
          (
            title: copy.timeAttackTitle,
            subtitle: copy.timeAttackSummary,
            icon: Icons.timer_outlined,
            open: (context) => _push(
              context,
              PaceModeScreen(
                mode: GameMode.timeAttack,
                openGame: _screenForGame,
              ),
            ),
          ),
          (
            title: copy.campaignTitle,
            subtitle: copy.campaignSummary,
            icon: Icons.flag_outlined,
            open: (context) => _push(
              context,
              CampaignScreen(
                store: widget.historyStore,
                openGame: _screenForGame,
              ),
            ),
          ),
          (
            title: copy.bestTitle,
            subtitle: copy.bestSummary,
            icon: Icons.military_tech_outlined,
            open: (context) => _push(
              context,
              PersonalBestScreen(
                store: widget.historyStore,
                openGame: _screenForGame,
              ),
            ),
          ),
          (
            title: copy.skillFocusTitle,
            subtitle: copy.skillFocusSummary,
            icon: Icons.center_focus_strong_outlined,
            open: (context) => _push(
              context,
              PersonalBestScreen(
                store: widget.historyStore,
                openGame: _screenForGame,
                skillFocus: true,
              ),
            ),
          ),
          if (seeded != null)
            (
              title: copy.duelTitle,
              subtitle: copy.duelSummary,
              icon: Icons.people_outline,
              open: (context) => _push(
                context,
                LocalDuelSetupScreen(store: seeded, openGame: _screenForGame),
              ),
            ),
        ],
      ),
    );
  }

  Widget _dailyPage() => DailyTrainingScreen(
    store: widget.dailyTrainingStore,
    openGame: _screenForGame,
    openAssessment: _openAssessment,
    settings: _settings.values,
  );

  void _openAssessment(BuildContext context) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => QuickAdditionScreen(
        initialSeed: _seed(AdditionDeck.maxSeed),
        store: widget.additionAssessmentStore,
        assessment: true,
      ),
    ),
  );

  void _openTrainingSetup(BuildContext context) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => TrainingSetupScreen(
        controller: _settings,
        openGame: _screenForGame,
        openAssessment: _openAssessment,
        openTrainingReminder: _openTrainingReminder,
      ),
    ),
  );

  void _openTrainingReminder(BuildContext context) =>
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => const TrainingReminderScreen(
            reminders: PlatformTrainingReminders(),
          ),
        ),
      );

  Widget _journeyPage() => JourneyScreen(
    store: widget.trainingProgressStore,
    openGarden: _openGarden,
  );

  Widget _historyPage({bool insights = false}) => HistoryScreen(
    store: widget.historyStore,
    files: widget.backupFiles,
    insights: insights,
  );

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _settings,
    builder: (context, _) {
      final settings = _settings.values;
      return MaterialApp(
        onGenerateTitle: (context) => AppLocalizations.of(context).brand,
        debugShowCheckedModeBanner: false,
        locale: switch (settings.language) {
          AppLanguage.system => null,
          AppLanguage.english => const Locale('en'),
          AppLanguage.vietnamese => const Locale('vi'),
        },
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: cogniviaTheme(
          Brightness.light,
          highContrast: settings.highContrast,
        ),
        darkTheme: cogniviaTheme(
          Brightness.dark,
          highContrast: settings.highContrast,
        ),
        highContrastTheme: cogniviaTheme(Brightness.light, highContrast: true),
        highContrastDarkTheme: cogniviaTheme(
          Brightness.dark,
          highContrast: true,
        ),
        themeAnimationDuration: settings.reduceMotion
            ? Duration.zero
            : kThemeAnimationDuration,
        themeMode: switch (settings.appearance) {
          AppAppearance.system => ThemeMode.system,
          AppAppearance.light => ThemeMode.light,
          AppAppearance.dark => ThemeMode.dark,
        },
        builder: (context, child) {
          final device = MediaQuery.of(context);
          return MediaQuery(
            data: device.copyWith(
              disableAnimations:
                  device.disableAnimations || settings.reduceMotion,
              textScaler: settings.textSize == AppTextSize.system
                  ? device.textScaler
                  : device.textScaler.clamp(
                      minScaleFactor: settings.textSize.multiplier,
                    ),
            ),
            child: FeedbackAudio(
              enabled: settings.soundEffects,
              child: child ?? const SizedBox.shrink(),
            ),
          );
        },
        home: PrimaryNavigation(
          train: _dailyPage,
          games: () => GameLibraryScreen(openGame: _screenForGame),
          insights: () => _historyPage(insights: true),
          journey: _journeyPage,
          home: _Home(
            openGame: _screenForGame,
            openBackup: _openBackup,
            openGarden: _openGarden,
            openJourney: (context) => Navigator.of(
              context,
            ).push(MaterialPageRoute<void>(builder: (_) => _journeyPage())),
            openDaily: (context) => Navigator.of(
              context,
            ).push(MaterialPageRoute<void>(builder: (_) => _dailyPage())),
            openModes: _openModes,
            openChallenge: widget.dailyChallengeStore == null
                ? null
                : (context) => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => DailyChallengeScreen(
                        store: widget.dailyChallengeStore!,
                        openGame: _screenForGame,
                      ),
                    ),
                  ),
            openHistory: (context) => Navigator.of(
              context,
            ).push(MaterialPageRoute<void>(builder: (_) => _historyPage())),
            openSettings: (context) => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => SettingsScreen(
                  controller: _settings,
                  openBackup: _openBackup,
                  openTrainingSetup: _openTrainingSetup,
                  openTrainingReminder: _openTrainingReminder,
                ),
              ),
            ),
            openTrainingSetup: _openTrainingSetup,
            showTrainingSetup:
                !_settings.busy &&
                _settings.available &&
                !settings.trainingSetupSeen,
            settingsBusy: _settings.busy,
            onLocaleChanged: (locale) => _settings.change(
              SettingsChange(
                language: locale.languageCode == 'vi'
                    ? AppLanguage.vietnamese
                    : AppLanguage.english,
              ),
            ),
          ),
        ),
      );
    },
  );

  int _seed(int maximum) => Random().nextInt(maximum) + 1;

  Widget _screenForGame(GameDefinition game, {int? seed, bool? timed}) {
    int pick(int maximum) => seed ?? _seed(maximum);
    return switch (game) {
      GameDefinition.memory => MemoryGridScreen(
        sessionStore: widget.sessionStore,
        initialSeed: seed,
      ),
      GameDefinition.logic => LogicGridScreen(
        initialSeed: pick(LogicPuzzle.maxSeed),
        store: widget.logicStore,
      ),
      GameDefinition.color => ColorConflictScreen(
        initialSeed: pick(ColorConflictDeck.maxSeed),
        initialTimed: timed ?? false,
        store: widget.colorStore,
      ),
      GameDefinition.addition => QuickAdditionScreen(
        initialSeed: pick(AdditionDeck.maxSeed),
        store: widget.additionStore,
      ),
      GameDefinition.rotation => MentalRotationScreen(
        initialSeed: pick(RotationPuzzle.maxSeed),
        store: widget.rotationStore,
      ),
      GameDefinition.reaction => ReactionTapScreen(
        initialSeed: pick(ReactionPlan.maxSeed),
        store: widget.reactionStore,
      ),
      GameDefinition.words => WordBuilderScreen(
        initialSeed: pick(WordBoard.maxSeed),
        store: widget.wordStore,
      ),
      GameDefinition.water => WaterSortScreen(
        initialSeed: pick(WaterPuzzle.maxSeed),
        store: widget.waterStore,
      ),
      GameDefinition.matrix => PatternMatrixScreen(
        initialSeed: pick(PatternPuzzle.maxSeed),
        store: widget.patternStore,
      ),
      GameDefinition.sequence => SequenceRecallScreen(
        initialSeed: pick(SequenceDeck.maxSeed),
        store: widget.expansionStore,
      ),
      GameDefinition.cardMatch => CardMatchScreen(
        initialSeed: pick(CardMatchDeck.maxSeed),
        store: widget.expansionStore,
      ),
      GameDefinition.numberSequence => NumberSequenceScreen(
        initialSeed: pick(NumberSequenceDeck.maxSeed),
        store: widget.expansionStore,
      ),
      GameDefinition.oddOneOut => OddOneOutScreen(
        initialSeed: pick(OddOneOutDeck.maxSeed),
        store: widget.expansionStore,
      ),
      GameDefinition.sudoku => MiniSudokuScreen(
        initialSeed: pick(SudokuPuzzle.maxSeed),
        store: widget.expansionStore,
      ),
      GameDefinition.focusTarget => FocusTargetScreen(
        initialSeed: pick(FocusTargetDeck.maxSeed),
        store: widget.expansionStore,
      ),
      GameDefinition.visualSearch => VisualSearchScreen(
        initialSeed: pick(VisualSearchDeck.maxSeed),
        store: widget.expansionStore,
      ),
      GameDefinition.subtraction => QuickSubtractionScreen(
        initialSeed: pick(SubtractionDeck.maxSeed),
        store: widget.expansionStore,
      ),
      GameDefinition.multiplication => MultiplicationRushScreen(
        initialSeed: pick(MultiplicationDeck.maxSeed),
        store: widget.expansionStore,
      ),
      GameDefinition.cubeCounting => CubeCountingScreen(
        initialSeed: pick(CubeCountingDeck.maxSeed),
        store: widget.expansionStore,
      ),
      GameDefinition.quickMatch => QuickMatchScreen(
        initialSeed: pick(QuickMatchDeck.maxSeed),
        store: widget.expansionStore,
      ),
      GameDefinition.hanoi => TowerOfHanoiScreen(
        initialSeed: pick(HanoiPuzzle.maxSeed),
        store: widget.expansionStore,
      ),
      GameDefinition.shapeSequence => ShapeSequenceScreen(
        initialSeed: pick(ShapeSequenceDeck.maxSeed),
        store: widget.expansionStore,
      ),
      GameDefinition.anagram => AnagramScreen(
        initialSeed: pick(AnagramDeck.maxSeed),
        store: widget.expansionStore,
      ),
      GameDefinition.objectRecall ||
      GameDefinition.colorRecall ||
      GameDefinition.faceName ||
      GameDefinition.soundMemory ||
      GameDefinition.memoryPath ||
      GameDefinition.hiddenObjects ||
      GameDefinition.flashMemory ||
      GameDefinition.reverseSequence ||
      GameDefinition.symbolRecall ||
      GameDefinition.storyRecall ||
      GameDefinition.wordRecall ||
      GameDefinition.dualMemory ||
      GameDefinition.visualSnapshot ||
      GameDefinition.locationRecall ||
      GameDefinition.memoryMatrix ||
      GameDefinition.nBack ||
      GameDefinition.symbolSequence ||
      GameDefinition.truthLies ||
      GameDefinition.constraintPuzzle ||
      GameDefinition.codeBreaker ||
      GameDefinition.balanceLogic ||
      GameDefinition.orderPuzzle ||
      GameDefinition.deductionCards ||
      GameDefinition.booleanChallenge ||
      GameDefinition.logicGates ||
      GameDefinition.setTheory ||
      GameDefinition.shapeDeduction ||
      GameDefinition.riverCrossing ||
      GameDefinition.knightsTour ||
      GameDefinition.dominoLogic ||
      GameDefinition.ruleDiscovery ||
      GameDefinition.detectiveLogic ||
      GameDefinition.movingTarget ||
      GameDefinition.differenceHunt ||
      GameDefinition.symbolScanner ||
      GameDefinition.focusShift ||
      GameDefinition.targetCounting ||
      GameDefinition.ignoreNoise ||
      GameDefinition.selectiveAttention ||
      GameDefinition.signalWatch ||
      GameDefinition.trailConnect ||
      GameDefinition.peripheralFocus ||
      GameDefinition.visualFilter ||
      GameDefinition.attentionSwitch ||
      GameDefinition.divisionMaster ||
      GameDefinition.numberBalance ||
      GameDefinition.equationBuilder ||
      GameDefinition.missingNumber ||
      GameDefinition.mathSprint ||
      GameDefinition.fractionMatch ||
      GameDefinition.percentageChallenge ||
      GameDefinition.estimation ||
      GameDefinition.numberTower ||
      GameDefinition.mentalArithmetic ||
      GameDefinition.numberSorting ||
      GameDefinition.targetNumber ||
      GameDefinition.primeHunter ||
      GameDefinition.mathMatrix ||
      GameDefinition.ratioPuzzle ||
      GameDefinition.arithmeticPath ||
      GameDefinition.financialMath ||
      GameDefinition.mirrorImage ||
      GameDefinition.paperFolding ||
      GameDefinition.tangram ||
      GameDefinition.shapeAssembly ||
      GameDefinition.perspectiveMatch ||
      GameDefinition.threeDRotation ||
      GameDefinition.shadowMatch ||
      GameDefinition.blockConstruction ||
      GameDefinition.mazeNavigation ||
      GameDefinition.objectOrientation ||
      GameDefinition.spatialGrid ||
      GameDefinition.shapeTransformation ||
      GameDefinition.isometricBuilder ||
      GameDefinition.colorRush ||
      GameDefinition.rapidSorting ||
      GameDefinition.symbolSprint ||
      GameDefinition.flashCompare ||
      GameDefinition.speedDecision ||
      GameDefinition.numberRush ||
      GameDefinition.directionRush ||
      GameDefinition.reflexSwitch ||
      GameDefinition.colorPattern ||
      GameDefinition.rhythmPattern ||
      GameDefinition.symmetry ||
      GameDefinition.patternCompletion ||
      GameDefinition.mosaicMatch ||
      GameDefinition.fractalPattern ||
      GameDefinition.tilePattern ||
      GameDefinition.visualAnalogy ||
      GameDefinition.gridTransformation ||
      GameDefinition.hiddenRule ||
      GameDefinition.patternSorting ||
      GameDefinition.sequenceEvolution ||
      GameDefinition.multiAttribute ||
      GameDefinition.pipeConnect ||
      GameDefinition.flowNetwork ||
      GameDefinition.sokoban ||
      GameDefinition.unblock ||
      GameDefinition.resourcePlanner ||
      GameDefinition.routeOptimizer ||
      GameDefinition.bridgeBuilder ||
      GameDefinition.circuitPuzzle ||
      GameDefinition.slidingPuzzle ||
      GameDefinition.trafficControl ||
      GameDefinition.gearPuzzle ||
      GameDefinition.chainReaction ||
      GameDefinition.limitedMoves ||
      GameDefinition.splitAttention ||
      GameDefinition.airTraffic ||
      GameDefinition.trainDispatcher ||
      GameDefinition.kitchenManager ||
      GameDefinition.dualArithmetic ||
      GameDefinition.signalManager ||
      GameDefinition.memoryReaction ||
      GameDefinition.controlCenter ||
      GameDefinition.synonymMatch ||
      GameDefinition.antonymMatch ||
      GameDefinition.wordAssociation ||
      GameDefinition.sentenceOrder ||
      GameDefinition.missingWord ||
      GameDefinition.readingSprint ||
      GameDefinition.readingComprehension ||
      GameDefinition.vocabularyRecall ||
      GameDefinition.spellingChallenge ||
      GameDefinition.grammarFix ||
      GameDefinition.wordCategories ||
      GameDefinition.verbalAnalogy ||
      GameDefinition.contextClues ||
      GameDefinition.numberRecall => PremiumGameLockedScreen(game: game),
      GameDefinition.taskSwitching => TaskSwitchingScreen(
        initialSeed: pick(SwitchingDeck.maxSeed),
        store: widget.expansionStore,
      ),
      GameDefinition.dual => DualTaskScreen(
        initialSeed: pick(DualRun.maxSeed),
        initialTimed: timed ?? false,
        store: widget.dualStore,
      ),
    };
  }
}

class _Home extends StatelessWidget {
  const _Home({
    required this.onLocaleChanged,
    required this.openGame,
    required this.openBackup,
    required this.openHistory,
    required this.openGarden,
    required this.openJourney,
    required this.openDaily,
    required this.openChallenge,
    required this.openModes,
    required this.openSettings,
    required this.openTrainingSetup,
    required this.showTrainingSetup,
    required this.settingsBusy,
  });

  final ValueChanged<Locale> onLocaleChanged;
  final Widget Function(GameDefinition) openGame;
  final ValueChanged<BuildContext> openBackup;
  final ValueChanged<BuildContext> openHistory;
  final ValueChanged<BuildContext> openGarden;
  final ValueChanged<BuildContext> openJourney;
  final ValueChanged<BuildContext> openDaily;
  final ValueChanged<BuildContext>? openChallenge;
  final ValueChanged<BuildContext> openModes;
  final ValueChanged<BuildContext> openSettings;
  final ValueChanged<BuildContext> openTrainingSetup;
  final bool showTrainingSetup;
  final bool settingsBusy;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final primaryActions = Wrap(
      spacing: 8,
      runSpacing: 6,
      children: [
        _launchButton(context, copy, GameDefinition.memory),
        FilledButton.tonalIcon(
          onPressed: () => openDaily(context),
          icon: const Icon(Icons.today_outlined),
          label: Text(copy.dailyTitle),
        ),
        if (openChallenge case final open?)
          FilledButton.tonalIcon(
            onPressed: () => open(context),
            icon: const Icon(Icons.emoji_events_outlined),
            label: Text(copy.challengeTitle),
          ),
        OutlinedButton.icon(
          onPressed: () => openModes(context),
          icon: const Icon(Icons.apps_rounded),
          label: Text(copy.modesTitle),
        ),
        if (showTrainingSetup)
          TextButton.icon(
            onPressed: () => openTrainingSetup(context),
            icon: const Icon(Icons.tune_rounded),
            label: Text(copy.setupTitle),
          ),
      ],
    );
    final games = Wrap(
      spacing: 8,
      runSpacing: 6,
      children: [
        for (final game in GameDefinition.values)
          if (game != GameDefinition.memory && game.access == GameAccess.free)
            _launchButton(context, copy, game),
      ],
    );
    final progress = Wrap(
      spacing: 8,
      runSpacing: 6,
      children: [
        OutlinedButton.icon(
          onPressed: () => openHistory(context),
          icon: const Icon(Icons.history_rounded),
          label: Text(copy.historyTitle),
        ),
        OutlinedButton.icon(
          onPressed: () => openGarden(context),
          icon: const Icon(Icons.yard_outlined),
          label: Text(copy.gardenTitle),
        ),
        OutlinedButton.icon(
          onPressed: () => openJourney(context),
          icon: const Icon(Icons.route_outlined),
          label: Text(copy.journeyTitle),
        ),
        TextButton.icon(
          onPressed: () => openBackup(context),
          icon: const Icon(Icons.inventory_2_outlined),
          label: Text(copy.backupTitle),
        ),
      ],
    );

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1088),
            child: CustomScrollView(
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(24, 14, 24, 0),
                  sliver: SliverToBoxAdapter(
                    child: Row(
                      children: [
                        const _BrandMark(),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            copy.brand,
                            style: theme.textTheme.titleLarge,
                          ),
                        ),
                        IconButton(
                          tooltip: copy.gameLibrary,
                          icon: const Icon(Icons.apps_rounded),
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) =>
                                  GameLibraryScreen(openGame: openGame),
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: copy.settingsTitle,
                          icon: const Icon(Icons.settings_outlined),
                          onPressed: () => openSettings(context),
                        ),
                        PopupMenuButton<Locale>(
                          enabled: !settingsBusy,
                          tooltip: copy.language,
                          icon: const Icon(Icons.language_rounded),
                          onSelected: onLocaleChanged,
                          itemBuilder: (_) => [
                            PopupMenuItem(
                              value: const Locale('en'),
                              child: Text(copy.english),
                            ),
                            PopupMenuItem(
                              value: const Locale('vi'),
                              child: Text(copy.vietnamese),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                SliverLayoutBuilder(
                  builder: (context, constraints) {
                    final wide = constraints.crossAxisExtent >= 788;
                    final text = Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          copy.homeSection,
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: colors.primary,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Semantics(
                          header: true,
                          child: Text(
                            copy.memory,
                            style: wide
                                ? theme.textTheme.displayLarge
                                : theme.textTheme.displaySmall,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(copy.homeIntro, style: theme.textTheme.bodyLarge),
                        const SizedBox(height: 22),
                        primaryActions,
                      ],
                    );
                    final illustration = AspectRatio(
                      aspectRatio: wide ? 1.55 : 1.44,
                      child: CustomPaint(painter: _MemoryIllustration(colors)),
                    );
                    final hero = wide
                        ? Row(
                            children: [
                              Expanded(child: text),
                              const SizedBox(width: 44),
                              Expanded(child: illustration),
                            ],
                          )
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              text,
                              const SizedBox(height: 22),
                              illustration,
                            ],
                          );
                    return SliverToBoxAdapter(
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          minHeight: max(
                            0,
                            constraints.viewportMainAxisExtent -
                                constraints.precedingScrollExtent,
                          ),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Center(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                hero,
                                const SizedBox(height: 22),
                                games,
                                const SizedBox(height: 12),
                                progress,
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _launchButton(
    BuildContext context,
    AppLocalizations copy,
    GameDefinition game,
  ) {
    void launch() => Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => openGame(game)));
    final label = Text(game.playLabel(copy));
    if (game == GameDefinition.memory) {
      return FilledButton.icon(
        onPressed: launch,
        label: label,
        icon: const Icon(Icons.arrow_forward_rounded),
        iconAlignment: IconAlignment.end,
      );
    }
    return OutlinedButton.icon(
      onPressed: launch,
      icon: Icon(game.primary.icon),
      label: label,
    );
  }
}

class _BrandMark extends StatelessWidget {
  const _BrandMark();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return ExcludeSemantics(
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: colors.primary,
          borderRadius: BorderRadius.circular(12),
        ),
        alignment: Alignment.center,
        child: Icon(
          Icons.auto_awesome_rounded,
          size: 19,
          color: colors.onPrimary,
        ),
      ),
    );
  }
}

class _MemoryIllustration extends CustomPainter {
  const _MemoryIllustration(this.colors);

  final ColorScheme colors;

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;
    final panel = RRect.fromRectAndRadius(bounds, const Radius.circular(28));
    final paint = Paint()..color = colors.secondaryContainer;
    canvas.drawRRect(panel, paint);

    canvas.save();
    canvas.clipRRect(panel);
    paint
      ..color = colors.onSecondaryContainer.withValues(alpha: 0.10)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    for (var index = 0; index < 4; index++) {
      canvas.drawCircle(
        Offset(size.width * 0.49, size.height * 0.51),
        size.shortestSide * (0.30 + index * 0.11),
        paint,
      );
    }
    paint.style = PaintingStyle.fill;
    final unit = size.shortestSide / 4.4;
    canvas.translate(size.width / 2, size.height / 2);
    canvas.rotate(-0.16);
    for (var index = 0; index < 9; index++) {
      final x = (index % 3 - 1.5) * unit;
      final y = (index ~/ 3 - 1.5) * unit;
      final tile = RRect.fromRectAndRadius(
        Rect.fromLTWH(
          x + unit * 0.065,
          y + unit * 0.065,
          unit * 0.87,
          unit * 0.87,
        ),
        Radius.circular(unit * 0.19),
      );
      final marked = index == 1 || index == 3 || index == 8;
      paint.color = colors.shadow.withValues(alpha: 0.09);
      canvas.drawRRect(tile.shift(Offset(0, unit * 0.065)), paint);
      paint.color = marked ? colors.primary : colors.surface;
      canvas.drawRRect(tile, paint);
      final center = tile.center;
      final length = unit * 0.18;
      paint.color = marked ? colors.onPrimary : colors.outlineVariant;
      if (marked) {
        canvas.drawPath(
          Path()
            ..moveTo(center.dx, center.dy - length)
            ..lineTo(center.dx + length, center.dy)
            ..lineTo(center.dx, center.dy + length)
            ..lineTo(center.dx - length, center.dy)
            ..close(),
          paint,
        );
      } else {
        canvas.drawCircle(center, unit * 0.043, paint);
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_MemoryIllustration oldDelegate) =>
      oldDelegate.colors != colors;
}
