import '../games/framework/puzzle_levels.dart';
import '../core/design/kids_mode.dart';
import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show SystemUiOverlayStyle;
import 'package:quick_actions/quick_actions.dart';

import '../core/audio/feedback_audio.dart';
import '../core/design/cognivia_theme.dart';
import '../core/storage/app_settings.dart';
import '../core/storage/backup_files.dart';
import '../core/storage/game_history.dart';
import '../core/storage/history_scope.dart';
import '../core/storage/progress_backup.dart';
import '../core/audio/haptics.dart';
import '../core/design/game_thumbnail.dart';
import '../core/design/skill_palette.dart';
import '../features/backup/progress_backup_screen.dart';
import '../features/library/game_library_screen.dart';
import '../features/library/skill_screen.dart';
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
import '../features/welcome/welcome_film.dart';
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
import '../core/design/bv_kit.dart';
import 'primary_navigation.dart';
import '../features/purchases/paywall_screen.dart';
import '../features/purchases/premium_access.dart';
import '../games/framework/seeded_random.dart';
import 'premium_games.dart';
import '../features/insights/streak_pill.dart';
import 'achievements_button.dart';
import 'skill_carousel.dart';
import 'today_card.dart';
import '../core/audio/game_music.dart';
import '../core/design/finite_motion.dart';
import '../features/modes/daily_puzzles_screen.dart';
import '../features/insights/year_recap.dart';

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
    this.puzzleLevelStore,
    required this.gardenStore,
    required this.trainingProgressStore,
    required this.dailyTrainingStore,
    this.dailyChallengeStore,
    this.premium,
    this.loadFavourites,
    this.saveFavourites,
    this.loadWelcomeSeen,
    this.saveWelcomeSeen,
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
  final PuzzleLevelStore? puzzleLevelStore;
  final GardenStore gardenStore;
  final TrainingProgressStore trainingProgressStore;
  final DailyTrainingStore dailyTrainingStore;

  /// Enables Daily Challenge on the home screen when provided.
  final DailyChallengeStore? dailyChallengeStore;

  /// Store-backed premium access; null keeps premium games locked.
  final PremiumAccess? premium;

  /// Favourite games kept on the device; null hides favourites.
  final Future<Set<String>> Function()? loadFavourites;
  final Future<void> Function(Set<String> ids)? saveFavourites;

  /// Whether the welcome film was seen; null never shows it by itself.
  final Future<bool?> Function()? loadWelcomeSeen;
  final Future<void> Function()? saveWelcomeSeen;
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
    _setUpQuickActions();
  }

  final _navigator = GlobalKey<NavigatorState>();

  /// Long-press shortcuts on the app icon (Android and iOS).
  void _setUpQuickActions() {
    if (kIsWeb ||
        (defaultTargetPlatform != TargetPlatform.android &&
            defaultTargetPlatform != TargetPlatform.iOS)) {
      return;
    }
    const actions = QuickActions();
    // Shortcuts are optional: a missing plugin (tests, some devices) is fine.
    actions
        .initialize((type) {
          final context = _navigator.currentContext;
          if (context == null) return;
          final page = switch (type) {
            'daily' => _dailyPage(),
            'challenge' when widget.dailyChallengeStore != null =>
              DailyChallengeScreen(
                store: widget.dailyChallengeStore!,
                openGame: _screenForGame,
              ),
            _ => null,
          };
          if (page != null) _push(context, page);
        })
        .catchError((Object _) {});
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final context = _navigator.currentContext;
      if (context == null) return;
      final copy = AppLocalizations.of(context);
      actions
          .setShortcutItems([
            ShortcutItem(type: 'daily', localizedTitle: copy.dailyTitle),
            if (widget.dailyChallengeStore != null)
              ShortcutItem(
                type: 'challenge',
                localizedTitle: copy.challengeTitle,
              ),
          ])
          .catchError((Object _) {});
    });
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
          (
            title: copy.yearRecapTitle(DateTime.now().year),
            subtitle: copy.yearRecapSummary,
            icon: Icons.auto_awesome_rounded,
            open: (context) => _push(
              context,
              YearRecapScreen(
                history: () async {
                  try {
                    return await widget.historyStore.historyForExport();
                  } on HistoryExportTooLarge {
                    return (await widget.historyStore.completedHistory(
                      limit: 500,
                    )).entries;
                  }
                },
                gameTitle: (copy, game) => game.title(copy),
                skillName: (copy, skill) => skill.label(copy),
              ),
            ),
          ),
          (
            title: copy.dailyPuzzlesTitle,
            subtitle: copy.dailyPuzzlesSummary,
            icon: Icons.today_rounded,
            open: (context) => _push(
              context,
              DailyPuzzlesScreen(
                open: (context, game, seed) =>
                    _push(context, _screenForGame(game, seed: seed)),
                scores: (game) async => [
                  for (final entry
                      in (await widget.historyStore.completedHistory(
                        game: game,
                        limit: 200,
                      )).entries)
                    entry.score,
                ],
              ),
            ),
          ),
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
    listenable: Listenable.merge([
      _settings,
      readableFont,
      kidsMode,
      ?widget.premium,
    ]),
    builder: (context, _) {
      final settings = _settings.values;
      return MaterialApp(
        navigatorKey: _navigator,
        onGenerateTitle: (context) => AppLocalizations.of(context).brand,
        navigatorObservers: [homeRouteObserver],
        debugShowCheckedModeBanner: false,
        locale: settings.language.locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        localeListResolutionCallback: resolveAppLocale,
        theme: cogniviaTheme(
          Brightness.light,
          readable: readableFont.value,
          highContrast: settings.highContrast,
        ),
        darkTheme: cogniviaTheme(
          Brightness.dark,
          readable: readableFont.value,
          highContrast: settings.highContrast,
        ),
        highContrastTheme: cogniviaTheme(
          Brightness.light,
          highContrast: true,
          readable: readableFont.value,
        ),
        highContrastDarkTheme: cogniviaTheme(
          Brightness.dark,
          readable: readableFont.value,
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
              // Kids mode reads at least 115% so young players see clearly.
              textScaler: switch (settings.textSize == AppTextSize.system
                  ? device.textScaler
                  : device.textScaler.clamp(
                      minScaleFactor: settings.textSize.multiplier,
                    )) {
                final scaler when kidsMode.value => scaler.clamp(
                  minScaleFactor: 1.15,
                ),
                final scaler => scaler,
              },
            ),
            // Pages without a bar of their own would keep the icons of the
            // page before them.
            child: AnnotatedRegion<SystemUiOverlayStyle>(
              value: bvSystemBars(Theme.of(context).brightness),
              child: FeedbackAudio(
                enabled: settings.soundEffects,
                child: HistoryScope(
                  store: widget.historyStore,
                  child: child ?? const SizedBox.shrink(),
                ),
              ),
            ),
          );
        },
        home: WelcomeGate(
          load: widget.loadWelcomeSeen,
          save: widget.saveWelcomeSeen,
          child: PrimaryNavigation(
            train: _dailyPage,
            games: () => GameLibraryScreen(
              openGame: _screenForGame,
              premiumUnlocked: widget.premium?.entitled ?? false,
              recent: _recentGames,
              loadFavourites: widget.loadFavourites,
              saveFavourites: widget.saveFavourites,
            ),
            insights: () => _historyPage(insights: true),
            journey: _journeyPage,
            home: _Home(
              premiumUnlocked: widget.premium?.entitled ?? false,
              loadToday: widget.dailyTrainingStore.loadDailyTraining,
              allHistory: () async {
                try {
                  return await widget.historyStore.historyForExport();
                } on HistoryExportTooLarge {
                  // Very long histories: the latest sessions are enough here.
                  return (await widget.historyStore.completedHistory(
                    limit: 100,
                  )).entries;
                }
              },
              activity: (asOf) => widget.historyStore.historyActivity(
                HistoryWindow.year,
                asOf: asOf,
              ),
              recent: () async => (await widget.historyStore.completedHistory(
                limit: 100,
              )).entries,
              recentGames: _recentGames,
              openQuick: switch (widget.dailyChallengeStore) {
                final seeded? => (context) => _push(
                  context,
                  PlaylistScreen(
                    mode: GameMode.quickTraining,
                    store: seeded,
                    openGame: _screenForGame,
                  ),
                ),
                null => null,
              },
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
                    openPremium: switch (widget.premium) {
                      final access?
                          when access.storeAvailable || access.entitled =>
                        (context) => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => PaywallScreen(access: access),
                          ),
                        ),
                      _ => null,
                    },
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
                SettingsChange(language: AppLanguage.fromLocale(locale)),
              ),
            ),
          ),
        ),
      );
    },
  );

  int _seed(int maximum) => Random().nextInt(maximum) + 1;

  Future<List<GameDefinition>> _recentGames() async {
    final played = <GameDefinition>{};
    HistoryCursor? after;
    do {
      final page = await widget.historyStore.completedHistory(
        after: after,
        limit: 100,
      );
      played.addAll(page.entries.map((entry) => entry.game));
      after = page.next;
    } while (after != null && played.length < GameDefinition.values.length);
    return played.toList();
  }

  Widget _screenForGame(GameDefinition game, {int? seed, bool? timed}) =>
      GameSkillScope(
        skill: game.primary,
        game: game,
        history: () async => (await widget.historyStore.completedHistory(
          game: game,
          limit: 11,
        )).entries,
        child: SkillTheme(
          skill: game.primary,
          child: GameMusic(
            skill: game.primary,
            child: _gameScreen(game, seed: seed, timed: timed),
          ),
        ),
      );

  Widget _gameScreen(GameDefinition game, {int? seed, bool? timed}) {
    int pick(int maximum) => seed ?? _seed(maximum);
    // Free games that live in the premium factory (the round 5 swap).
    if (game == GameDefinition.wordGrid || game == GameDefinition.nonogram) {
      return premiumGameScreen(
        game,
        seed: pick(SeededRandom.maxSeed),
        store: widget.expansionStore,
        levelStore: widget.puzzleLevelStore,
      );
    }
    if (game.access == GameAccess.premium) {
      final premium = widget.premium;
      if ((premium != null && premium.entitled) ||
          game == weeklyFreeGame(DateTime.now())) {
        return premiumGameScreen(
          game,
          seed: pick(SeededRandom.maxSeed),
          store: widget.expansionStore,
          levelStore: widget.puzzleLevelStore,
        );
      }
      return PremiumGameLockedScreen(game: game, premium: premium);
    }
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
        levelStore: widget.puzzleLevelStore,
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
      GameDefinition.wordGrid ||
      GameDefinition.wordGuess ||
      GameDefinition.fourGroups ||
      GameDefinition.brevity ||
      GameDefinition.wordLadder ||
      GameDefinition.letterHive ||
      GameDefinition.miniCrossword ||
      GameDefinition.themeSearch ||
      GameDefinition.nonogram ||
      GameDefinition.logicMines ||
      GameDefinition.takuzu ||
      GameDefinition.futoshiki ||
      GameDefinition.skyscrapers ||
      GameDefinition.akari ||
      GameDefinition.kenKen ||
      GameDefinition.starBattle ||
      GameDefinition.mateInOne ||
      GameDefinition.lightsOut ||
      GameDefinition.tileMerge ||
      GameDefinition.dotEstimate ||
      GameDefinition.moreOrLess ||
      GameDefinition.makeTarget ||
      GameDefinition.pinballRecall ||
      GameDefinition.riverWatch ||
      GameDefinition.spatialMatch ||
      GameDefinition.noRepeat ||
      GameDefinition.drumBeat ||
      GameDefinition.towerStack ||
      GameDefinition.numberLink ||
      GameDefinition.flightPath ||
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
    required this.loadToday,
    required this.recent,
    required this.recentGames,
    required this.allHistory,
    required this.activity,
    this.openQuick,
    this.premiumUnlocked = false,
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
  final bool premiumUnlocked;
  final Future<DailyTrainingPlan> Function(DateTime day) loadToday;
  final Future<List<HistoryEntry>> Function() recent;
  final Future<List<GameDefinition>> Function() recentGames;
  final Future<List<HistoryEntry>> Function() allHistory;
  final ValueChanged<BuildContext>? openQuick;
  final Future<List<HistoryActivityDay>> Function(DateTime asOf) activity;

  void _openMenu(BuildContext context, AppLocalizations copy) {
    showBvSheet<void>(
      context,
      title: copy.menuTitle,
      builder: (sheet) => Column(
        children: [
          BvSheetOption(
            icon: Icons.grid_view_rounded,
            label: copy.gameLibrary,
            onTap: () {
              Navigator.of(sheet).pop();
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => GameLibraryScreen(
                    openGame: openGame,
                    premiumUnlocked: premiumUnlocked,
                    recent: recentGames,
                  ),
                ),
              );
            },
          ),
          BvSheetOption(
            icon: Icons.settings_rounded,
            label: copy.settingsTitle,
            color: Theme.of(context).colorScheme.tertiary,
            onTap: () {
              Navigator.of(sheet).pop();
              openSettings(context);
            },
          ),
          BvSheetOption(
            icon: Icons.language_rounded,
            label: copy.language,
            subtitle: AppLanguage.fromLocale(
              Localizations.localeOf(context),
            ).nativeName,
            color: Theme.of(context).colorScheme.secondary,
            onTap: () {
              Navigator.of(sheet).pop();
              _chooseLanguage(context, copy);
            },
          ),
        ],
      ),
    );
  }

  void _chooseLanguage(BuildContext context, AppLocalizations copy) {
    final current = AppLanguage.fromLocale(Localizations.localeOf(context));
    showBvSheet<void>(
      context,
      title: copy.language,
      builder: (sheet) => Column(
        children: [
          for (final language in AppLanguage.values)
            if (language.locale != null)
              BvSheetOption(
                icon: Icons.translate_rounded,
                label: language.nativeName!,
                selected: current == language,
                onTap: () {
                  Navigator.of(sheet).pop();
                  if (!settingsBusy) onLocaleChanged(language.locale!);
                },
              ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final theme = Theme.of(context);
    void launch(GameDefinition game) => Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => openGame(game)));
    final free = [
      for (final game in GameDefinition.values)
        if (game.access == GameAccess.free) game,
    ];
    Widget section(String title) => Padding(
      padding: const EdgeInsets.fromLTRB(0, 26, 0, 12),
      child: Semantics(
        header: true,
        child: Text(title, style: theme.textTheme.titleLarge),
      ),
    );
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1088),
            child: RefreshIndicator(
              onRefresh: refreshHome,
              child: ScrollTopOnTick(
                builder: (context, controller) => Stack(
                  children: [
                    Positioned.fill(
                      child: ParallaxDecor(controller: controller),
                    ),
                    SingleChildScrollView(
                      controller: controller,
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              const _BrandMark(),
                              const SizedBox(width: 10),
                              Expanded(
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: AlignmentDirectional.centerStart,
                                  child: Text(
                                    copy.brand,
                                    maxLines: 1,
                                    style: theme.textTheme.titleLarge,
                                  ),
                                ),
                              ),
                              StreakPill(activity: activity),
                              IconButton.filledTonal(
                                tooltip: copy.menuTitle,
                                icon: const SpinOnTap(
                                  turns: .25,
                                  child: Icon(Icons.apps_rounded),
                                ),
                                onPressed: () => _openMenu(context, copy),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          if (showTrainingSetup) ...[
                            // First run: play before any questions.
                            Card(
                              color: theme.colorScheme.secondaryContainer,
                              child: ListTile(
                                contentPadding: const EdgeInsets.all(14),
                                leading: SizedBox.square(
                                  dimension: 52,
                                  child: GameThumbnail(
                                    game: GameDefinition.addition,
                                    radius: 14,
                                  ),
                                ),
                                title: Text(
                                  copy.homeTryFirst,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                subtitle: Text(copy.homeTryFirstHelp),
                                trailing: const Icon(Icons.play_circle_rounded),
                                onTap: () => launch(GameDefinition.addition),
                              ),
                            ),
                            const SizedBox(height: 12),
                          ],
                          TodayCard(
                            loadToday: loadToday,
                            recent: recent,
                            openDaily: () => openDaily(context),
                            openChallenge: switch (openChallenge) {
                              final open? => () => open(context),
                              null => null,
                            },
                            openQuick: switch (openQuick) {
                              final open? => () => open(context),
                              null => null,
                            },
                            openSkill: (skill) => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => SkillScreen(
                                  skill: skill,
                                  openGame: openGame,
                                  premiumUnlocked: premiumUnlocked,
                                  history: allHistory,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 18),
                          SkillCarousel(
                            openSkill: (skill) => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => SkillScreen(
                                  skill: skill,
                                  openGame: openGame,
                                  premiumUnlocked: premiumUnlocked,
                                  history: allHistory,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              FilledButton.tonalIcon(
                                style: FilledButton.styleFrom(
                                  minimumSize: const Size(48, 40),
                                ),
                                onPressed: () => openModes(context),
                                icon: const Icon(Icons.auto_awesome_rounded),
                                label: Text(copy.modesTitle),
                              ),
                              if (showTrainingSetup)
                                OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                    minimumSize: const Size(48, 40),
                                  ),
                                  onPressed: () => openTrainingSetup(context),
                                  icon: const Icon(Icons.tune_rounded),
                                  label: Text(copy.setupTitle),
                                ),
                            ],
                          ),
                          section(copy.homeSection),
                          LayoutBuilder(
                            builder: (context, constraints) {
                              final columns = max(
                                2,
                                constraints.maxWidth ~/ 190,
                              );
                              final width =
                                  (constraints.maxWidth - 12 * (columns - 1)) /
                                  columns;
                              return Wrap(
                                spacing: 12,
                                runSpacing: 12,
                                children: [
                                  for (final game in free)
                                    SizedBox(
                                      width: width,
                                      height: width / .78,
                                      child: _HomeGameCard(
                                        game: game,
                                        onTap: () => launch(game),
                                      ),
                                    ),
                                ],
                              );
                            },
                          ),
                          section(copy.homeProgress),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              AchievementsButton(history: allHistory),
                              FilledButton.tonalIcon(
                                onPressed: () => openHistory(context),
                                icon: const Icon(Icons.history_rounded),
                                label: Text(copy.historyTitle),
                              ),
                              FilledButton.tonalIcon(
                                key: gardenButtonKey,
                                onPressed: () => openGarden(context),
                                icon: const Icon(Icons.yard_outlined),
                                label: Text(copy.gardenTitle),
                              ),
                              FilledButton.tonalIcon(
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
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A free game on home: its illustration, title and skill. Screen readers
/// hear the play action, the same label the old home buttons used.
class _HomeGameCard extends StatelessWidget {
  const _HomeGameCard({required this.game, required this.onTap});

  final GameDefinition game;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final skill = game.primary.colors(theme.brightness);
    return Semantics(
      button: true,
      label: game.playLabel(copy),
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        color: theme.colorScheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(22),
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: Hero(
                  tag: 'art-${game.id}',
                  createRectTween: artHeroArc,
                  child: PopOutArt(game: game),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      game.title(copy),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        CircleAvatar(radius: 4, backgroundColor: skill.glow),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            game.primary.label(copy),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: skill.ink,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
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
        child: Image.asset(
          'assets/art/brand/logo-fg.png',
          width: 34,
          height: 34,
        ),
      ),
    );
  }
}

/// The device's first language that has a translation, otherwise English
/// (Flutter would otherwise fall back to the first supported locale).
Locale resolveAppLocale(List<Locale>? preferred, Iterable<Locale> supported) {
  final wanted = preferred ?? const <Locale>[];
  final known = wanted.any(
    (p) => supported.any((s) => s.languageCode == p.languageCode),
  );
  return known
      ? basicLocaleListResolution(wanted, supported)
      : const Locale('en');
}
