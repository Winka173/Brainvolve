import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart' as launcher;

import '../../core/audio/feedback_audio.dart';
import '../../core/audio/feedback_cue.dart';
import '../../core/audio/game_music.dart';
import '../../core/audio/haptics.dart';
import '../../core/design/busy_over.dart';
import '../../core/design/bv_kit.dart';
import '../../core/design/finite_motion.dart';
import '../../core/design/kids_mode.dart';
import '../../core/design/motion.dart';
import '../../core/storage/app_settings.dart';
import '../../l10n/generated/app_localizations.dart';
import '../cloud/account_row.dart';
import '../purchases/premium_access.dart';
import '../training/training_preferences.dart';
import '../training/training_reminder.dart';
import '../welcome/welcome_film.dart';
import 'credits_screen.dart';
import 'language_screen.dart';
import 'settings_controller.dart';

/// Brainvolve's privacy policy, linked from Settings and the account page.
final brainvolvePrivacyPolicy = Uri.parse(
  'https://winka.top/en/apps/brainvolve/privacy/',
);

/// Who you are first (account, Premium), then how you play, how the app looks
/// and sounds, your saved progress, and about. One kind of row throughout:
/// icon, name, what it is set to, and a switch or an arrow.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({
    super.key,
    required this.controller,
    required this.openBackup,
    this.deviceLanguage = AppLanguage.english,
    this.openAccount,
    this.openTrainingSetup,
    this.openTrainingReminder,
    this.openPremium,
    this.premium,
    this.reminders = const PlatformTrainingReminders(),
  });

  final SettingsController controller;
  final ValueChanged<BuildContext> openBackup;
  final AppLanguage deviceLanguage;

  /// Opens the account page; null in a build without accounts.
  final ValueChanged<BuildContext>? openAccount;
  final ValueChanged<BuildContext>? openTrainingSetup;
  final ValueChanged<BuildContext>? openTrainingReminder;

  /// Opens the premium screen (plans and restore) where Premium is sold.
  final ValueChanged<BuildContext>? openPremium;
  final PremiumAccess? premium;
  final TrainingReminders reminders;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(copy.settingsTitle)),
      body: ListenableBuilder(
        listenable: Listenable.merge([controller, ?premium]),
        builder: (context, _) => SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: BusyOver(
                busy: controller.busy,
                label: copy.settingsSaving,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 30),
                  children: [
                    if (!controller.available) _unavailable(copy),
                    AccountBuilder(
                      builder: (context, account) {
                        final rows = [
                          if (openAccount case final open? when account != null)
                            AccountRow(
                              account: account,
                              onTap: () => open(context),
                            ),
                          if (openPremium case final open?)
                            BvRow(
                              icon: Icons.workspace_premium_rounded,
                              label: copy.premiumTitle,
                              subtitle: (premium?.entitled ?? false)
                                  ? copy.premiumActive
                                  : copy.settingsPremiumHelp,
                              onTap: () => open(context),
                            ),
                        ];
                        return rows.isEmpty
                            ? const SizedBox.shrink()
                            : BvGroup(children: rows);
                      },
                    ),
                    _training(context, copy),
                    _display(context, copy),
                    _sound(context, copy),
                    BvGroup(
                      title: copy.homeProgress,
                      children: [
                        BvRow(
                          icon: Icons.inventory_2_outlined,
                          label: copy.backupTitle,
                          subtitle: copy.settingsBackupHelp,
                          onTap: () => openBackup(context),
                        ),
                      ],
                    ),
                    _about(context, copy),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _unavailable(AppLocalizations copy) => Card(
    margin: const EdgeInsets.only(bottom: 12),
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(liveRegion: true, child: Text(copy.settingsUnavailable)),
          TextButton(
            onPressed: controller.busy ? null : controller.retry,
            child: Text(copy.settingsRetry),
          ),
        ],
      ),
    ),
  );

  Widget _training(BuildContext context, AppLocalizations copy) {
    final values = controller.values;
    final chosen = [
      if (values.trainingGoal != TrainingGoal.none)
        values.trainingGoal.label(copy),
      if (values.trainingDuration != TrainingDuration.none)
        values.trainingDuration.label(copy),
    ];
    return BvGroup(
      title: copy.settingsSectionTraining,
      children: [
        if (openTrainingSetup case final open?)
          BvRow(
            icon: Icons.tune_rounded,
            label: copy.setupTitle,
            subtitle: chosen.isEmpty
                ? copy.settingsSetupHelp
                : chosen.join(' · '),
            onTap: () => open(context),
          ),
        if (openTrainingReminder case final open?)
          _ReminderRow(reminders: reminders, open: open),
        _switch(
          kidsMode,
          Icons.child_care_rounded,
          Icons.face_rounded,
          copy.settingsKidsMode,
          copy.settingsKidsModeHelp,
        ),
      ],
    );
  }

  Widget _display(BuildContext context, AppLocalizations copy) {
    final values = controller.values;
    final device = MediaQuery.highContrastOf(context);
    String appearance(AppAppearance value) => switch (value) {
      AppAppearance.system => copy.settingsSystem,
      AppAppearance.light => copy.settingsLight,
      AppAppearance.dark => copy.settingsDark,
    };
    String size(AppTextSize value) => switch (value) {
      AppTextSize.system => copy.settingsSystem,
      AppTextSize.comfortable => copy.settingsComfortable,
      AppTextSize.large => copy.settingsLarge,
    };
    String effects(EffectsLevel value) => switch (value) {
      EffectsLevel.full => copy.settingsEffectsFull,
      EffectsLevel.light => copy.settingsEffectsLight,
      EffectsLevel.off => copy.settingsEffectsOff,
    };
    return BvGroup(
      title: copy.settingsSectionDisplay,
      children: [
        BvRow(
          icon: Icons.language_rounded,
          label: copy.language,
          subtitle: values.language.nativeName ?? copy.settingsSystem,
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => LanguageScreen(
                controller: controller,
                deviceLanguage: deviceLanguage,
              ),
            ),
          ),
        ),
        BvRow(
          icon: Icons.contrast_rounded,
          label: copy.settingsAppearance,
          subtitle: appearance(values.appearance),
          onTap: () => _choose(
            context,
            title: copy.settingsAppearance,
            options: [
              (AppAppearance.system, Icons.brightness_auto_rounded),
              (AppAppearance.light, Icons.light_mode_outlined),
              (AppAppearance.dark, Icons.dark_mode_outlined),
            ],
            label: appearance,
            selected: values.appearance,
            pick: (value) =>
                controller.change(SettingsChange(appearance: value)),
          ),
        ),
        BvRow(
          icon: Icons.format_size_rounded,
          label: copy.settingsTextSize,
          subtitle: size(values.textSize),
          onTap: () => _choose(
            context,
            title: copy.settingsTextSize,
            options: [
              (AppTextSize.system, Icons.smartphone_outlined),
              (AppTextSize.comfortable, Icons.text_increase_rounded),
              (AppTextSize.large, Icons.format_size_rounded),
            ],
            label: size,
            selected: values.textSize,
            pick: (value) => controller.change(SettingsChange(textSize: value)),
          ),
        ),
        _switch(
          readableFont,
          Icons.text_fields_rounded,
          Icons.title_rounded,
          copy.settingsReadableFont,
          copy.settingsReadableFontHelp,
        ),
        SwitchListTile(
          secondary: const Icon(Icons.invert_colors_rounded),
          title: Text(copy.settingsContrast),
          subtitle: Text(copy.settingsContrastHelp),
          value: values.highContrast || device,
          // The device's own high contrast cannot be undone here.
          onChanged: device
              ? null
              : (on) => controller.change(SettingsChange(highContrast: on)),
        ),
        SwitchListTile(
          secondary: const Icon(Icons.animation_rounded),
          title: Text(copy.settingsMotion),
          subtitle: Text(copy.settingsMotionHelp),
          value: values.reduceMotion,
          onChanged: (on) =>
              controller.change(SettingsChange(reduceMotion: on)),
        ),
        ValueListenableBuilder(
          valueListenable: effectsLevel,
          builder: (context, level, _) {
            // With reduced motion nothing celebrates, whatever is chosen.
            final still = MediaQuery.disableAnimationsOf(context);
            return BvRow(
              icon: Icons.celebration_outlined,
              label: copy.settingsEffects,
              subtitle: effects(still ? EffectsLevel.off : level),
              onTap: still
                  ? null
                  : () => _choose(
                      context,
                      title: copy.settingsEffects,
                      help: copy.settingsEffectsHelp,
                      options: [
                        (EffectsLevel.full, Icons.celebration_rounded),
                        (EffectsLevel.light, Icons.auto_awesome_outlined),
                        (EffectsLevel.off, Icons.block_rounded),
                      ],
                      label: effects,
                      selected: level,
                      pick: (value) => effectsLevel.value = value,
                    ),
            );
          },
        ),
      ],
    );
  }

  Widget _sound(BuildContext context, AppLocalizations copy) {
    final on = controller.values.soundEffects;
    return BvGroup(
      title: Haptics.available
          ? copy.settingsSectionSoundHaptics
          : copy.settingsSectionSound,
      children: [
        SwitchListTile(
          secondary: SwitchIcon(
            on: on,
            onIcon: Icons.volume_up_rounded,
            offIcon: Icons.volume_off_outlined,
          ),
          title: Text(copy.feedbackSound),
          subtitle: Text(copy.feedbackSoundHelp),
          value: on,
          onChanged: (value) {
            if (!value) FeedbackAudio.stop();
            controller.change(SettingsChange(soundEffects: value));
          },
        ),
        if (on)
          BvRow(
            icon: Icons.play_arrow_rounded,
            label: copy.feedbackSoundPreview,
            trailing: const SizedBox.shrink(),
            onTap: () async {
              final played = await FeedbackAudio.preview(FeedbackCue.correct);
              if (!played && context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(copy.feedbackSoundUnavailable)),
                );
              }
            },
          ),
        _switch(
          gameMusicEnabled,
          Icons.music_note_rounded,
          Icons.music_off_outlined,
          copy.settingsGameMusic,
          copy.settingsGameMusicHelp,
        ),
        if (Haptics.available)
          _switch(
            hapticsEnabled,
            Icons.vibration_rounded,
            Icons.smartphone_outlined,
            copy.settingsHaptics,
            copy.settingsHapticsHelp,
            changed: (on) {
              if (on) Haptics.selection();
            },
          ),
      ],
    );
  }

  Widget _about(BuildContext context, AppLocalizations copy) => BvGroup(
    title: copy.settingsSectionAbout,
    children: [
      BvRow(
        icon: Icons.movie_outlined,
        label: copy.settingsWelcome,
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            fullscreenDialog: true,
            builder: (film) =>
                WelcomeFilm(onDone: () => Navigator.of(film).pop()),
          ),
        ),
      ),
      BvRow(
        icon: Icons.privacy_tip_outlined,
        label: copy.cloudPrivacy,
        trailing: const Icon(Icons.open_in_new_rounded, size: 20),
        onTap: () => launcher
            .launchUrl(
              brainvolvePrivacyPolicy,
              mode: launcher.LaunchMode.externalApplication,
            )
            .ignore(),
      ),
      BvRow(
        icon: Icons.favorite_outline_rounded,
        label: copy.settingsCredits,
        onTap: () => Navigator.of(
          context,
        ).push(MaterialPageRoute<void>(builder: (_) => const CreditsScreen())),
      ),
    ],
  );

  Widget _switch(
    ValueNotifier<bool> setting,
    IconData onIcon,
    IconData offIcon,
    String title,
    String help, {
    ValueChanged<bool>? changed,
  }) => ValueListenableBuilder(
    valueListenable: setting,
    builder: (context, on, _) => SwitchListTile(
      secondary: SwitchIcon(on: on, onIcon: onIcon, offIcon: offIcon),
      title: Text(title),
      subtitle: Text(help),
      value: on,
      onChanged: (value) {
        setting.value = value;
        changed?.call(value);
      },
    ),
  );

  void _choose<T>(
    BuildContext context, {
    required String title,
    required List<(T, IconData)> options,
    required String Function(T) label,
    required T selected,
    required ValueChanged<T> pick,
    String? help,
  }) => showBvSheet<void>(
    context,
    title: title,
    builder: (sheet) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (help != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
            child: Text(help),
          ),
        for (final (value, icon) in options)
          BvSheetOption(
            icon: icon,
            label: label(value),
            selected: value == selected,
            trailing: value == selected ? null : const SizedBox.shrink(),
            onTap: () {
              Navigator.of(sheet).pop();
              pick(value);
            },
          ),
      ],
    ),
  );
}

/// Says whether a reminder is set, and looks again after its page closes.
class _ReminderRow extends StatefulWidget {
  const _ReminderRow({required this.reminders, required this.open});

  final TrainingReminders reminders;
  final ValueChanged<BuildContext> open;

  @override
  State<_ReminderRow> createState() => _ReminderRowState();
}

class _ReminderRowState extends State<_ReminderRow> {
  TrainingReminderState? _state;
  ModalRoute<Object?>? _route;

  @override
  void initState() {
    super.initState();
    _read();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route == _route) return;
    _route?.secondaryAnimation?.removeStatusListener(_covered);
    _route = route;
    route?.secondaryAnimation?.addStatusListener(_covered);
  }

  @override
  void dispose() {
    _route?.secondaryAnimation?.removeStatusListener(_covered);
    super.dispose();
  }

  void _covered(AnimationStatus status) {
    if (status == AnimationStatus.dismissed) _read();
  }

  Future<void> _read() async {
    try {
      final state = await widget.reminders.read();
      if (mounted) setState(() => _state = state);
    } on Object {
      // The row still opens the page, which says what is wrong.
    }
  }

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final state = _state;
    final minutes = state?.minutes;
    final time = minutes == null
        ? null
        : TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60).format(context);
    return BvRow(
      icon: Icons.notifications_none_rounded,
      label: copy.reminderTitle,
      subtitle: time == null
          ? copy.reminderOff
          : state!.allowed
          ? copy.reminderDaily(time)
          : copy.reminderPaused(time),
      onTap: () => widget.open(context),
    );
  }
}
