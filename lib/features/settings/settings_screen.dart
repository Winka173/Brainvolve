import '../../core/cloud/cloud_account.dart';
import '../../core/cloud/cloud_config.dart';
import '../../core/design/busy_over.dart';
import '../../core/design/kids_mode.dart';
import '../cloud/cloud_screen.dart';
import 'package:flutter/material.dart';

import '../../core/audio/feedback_audio.dart';
import '../../core/audio/feedback_cue.dart';
import '../../core/storage/app_settings.dart';
import '../../l10n/generated/app_localizations.dart';
import 'settings_controller.dart';
import '../../core/audio/haptics.dart';
import '../../core/design/bv_kit.dart';
import '../../core/design/motion.dart';
import '../../core/audio/game_music.dart';
import '../../core/design/finite_motion.dart';
import '../welcome/welcome_film.dart';
import 'credits_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({
    super.key,
    required this.controller,
    required this.openBackup,
    this.openTrainingSetup,
    this.openTrainingReminder,
    this.openPremium,
  });

  final SettingsController controller;
  final ValueChanged<BuildContext> openBackup;
  final ValueChanged<BuildContext>? openTrainingSetup;
  final ValueChanged<BuildContext>? openTrainingReminder;

  /// Opens the premium screen (plans and restore) when a store exists.
  final ValueChanged<BuildContext>? openPremium;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(copy.settingsTitle)),
      body: ListenableBuilder(
        listenable: controller,
        builder: (context, _) {
          final values = controller.values;
          return SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: BusyOver(
                  busy: controller.busy,
                  label: copy.settingsSaving,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 30),
                    children: [
                      if (!controller.available)
                        _group(context, copy.settingsUnavailable, [
                          TextButton(
                            onPressed: controller.busy
                                ? null
                                : controller.retry,
                            child: Text(copy.settingsRetry),
                          ),
                        ]),
                      _group(context, copy.language, [
                        for (final language in AppLanguage.values)
                          _choice(
                            label: switch (language) {
                              AppLanguage.system => copy.settingsSystem,
                              _ => language.nativeName!,
                            },
                            selected: values.language == language,
                            change: SettingsChange(language: language),
                          ),
                      ]),
                      _group(context, copy.settingsAppearance, [
                        for (final appearance in AppAppearance.values)
                          _choice(
                            label: switch (appearance) {
                              AppAppearance.system => copy.settingsSystem,
                              AppAppearance.light => copy.settingsLight,
                              AppAppearance.dark => copy.settingsDark,
                            },
                            selected: values.appearance == appearance,
                            change: SettingsChange(appearance: appearance),
                          ),
                      ]),
                      _group(context, copy.settingsTextSize, [
                        for (final size in AppTextSize.values)
                          _choice(
                            label: switch (size) {
                              AppTextSize.system => copy.settingsSystem,
                              AppTextSize.comfortable =>
                                copy.settingsComfortable,
                              AppTextSize.large => copy.settingsLarge,
                            },
                            selected: values.textSize == size,
                            change: SettingsChange(textSize: size),
                          ),
                      ], help: copy.settingsTextHelp),
                      Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: SwitchListTile(
                          title: Text(copy.settingsContrast),
                          subtitle: Text(copy.settingsContrastHelp),
                          value:
                              values.highContrast ||
                              MediaQuery.highContrastOf(context),
                          onChanged:
                              controller.busy ||
                                  MediaQuery.highContrastOf(context)
                              ? null
                              : (value) => controller.change(
                                  SettingsChange(highContrast: value),
                                ),
                        ),
                      ),
                      Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: SwitchListTile(
                          title: Text(copy.settingsMotion),
                          subtitle: Text(copy.settingsMotionHelp),
                          value: values.reduceMotion,
                          onChanged: controller.busy
                              ? null
                              : (value) => controller.change(
                                  SettingsChange(reduceMotion: value),
                                ),
                        ),
                      ),
                      Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: ValueListenableBuilder(
                          valueListenable: effectsLevel,
                          builder: (context, level, _) => Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  copy.settingsEffects,
                                  style: Theme.of(
                                    context,
                                  ).textTheme.titleMedium,
                                ),
                                const SizedBox(height: 4),
                                Text(copy.settingsEffectsHelp),
                                const SizedBox(height: 10),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: [
                                    for (final (value, label) in [
                                      (
                                        EffectsLevel.full,
                                        copy.settingsEffectsFull,
                                      ),
                                      (
                                        EffectsLevel.light,
                                        copy.settingsEffectsLight,
                                      ),
                                      (
                                        EffectsLevel.off,
                                        copy.settingsEffectsOff,
                                      ),
                                    ])
                                      ChoiceChip(
                                        label: Text(label),
                                        selected: level == value,
                                        onSelected: (_) =>
                                            effectsLevel.value = value,
                                      ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: ValueListenableBuilder(
                          valueListenable: readableFont,
                          builder: (context, on, _) => SwitchListTile(
                            secondary: SwitchIcon(
                              on: on,
                              onIcon: Icons.text_fields_rounded,
                              offIcon: Icons.title_rounded,
                            ),
                            title: Text(copy.settingsReadableFont),
                            subtitle: Text(copy.settingsReadableFontHelp),
                            value: on,
                            onChanged: (value) => readableFont.value = value,
                          ),
                        ),
                      ),
                      Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: ValueListenableBuilder(
                          valueListenable: kidsMode,
                          builder: (context, on, _) => SwitchListTile(
                            secondary: SwitchIcon(
                              on: on,
                              onIcon: Icons.child_care_rounded,
                              offIcon: Icons.face_rounded,
                            ),
                            title: Text(copy.settingsKidsMode),
                            subtitle: Text(copy.settingsKidsModeHelp),
                            value: on,
                            onChanged: (value) => kidsMode.value = value,
                          ),
                        ),
                      ),
                      Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: ValueListenableBuilder(
                          valueListenable: gameMusicEnabled,
                          builder: (context, on, _) => SwitchListTile(
                            secondary: SwitchIcon(
                              on: on,
                              onIcon: Icons.music_note_rounded,
                              offIcon: Icons.music_off_outlined,
                            ),
                            title: Text(copy.settingsGameMusic),
                            subtitle: Text(copy.settingsGameMusicHelp),
                            value: on,
                            onChanged: (value) =>
                                gameMusicEnabled.value = value,
                          ),
                        ),
                      ),
                      if (Haptics.available)
                        Card(
                          margin: const EdgeInsets.only(bottom: 10),
                          child: ValueListenableBuilder(
                            valueListenable: hapticsEnabled,
                            builder: (context, on, _) => SwitchListTile(
                              secondary: SwitchIcon(
                                on: on,
                                onIcon: Icons.vibration_rounded,
                                offIcon: Icons.smartphone_outlined,
                              ),
                              title: Text(copy.settingsHaptics),
                              subtitle: Text(copy.settingsHapticsHelp),
                              value: on,
                              onChanged: (value) {
                                hapticsEnabled.value = value;
                                if (value) Haptics.selection();
                              },
                            ),
                          ),
                        ),
                      Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SwitchListTile(
                              title: Text(copy.feedbackSound),
                              subtitle: Text(copy.feedbackSoundHelp),
                              value: values.soundEffects,
                              onChanged: controller.busy
                                  ? null
                                  : (value) {
                                      if (!value) FeedbackAudio.stop();
                                      controller.change(
                                        SettingsChange(soundEffects: value),
                                      );
                                    },
                            ),
                            if (values.soundEffects)
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                ),
                                child: TextButton.icon(
                                  onPressed: () async {
                                    final played = await FeedbackAudio.preview(
                                      FeedbackCue.correct,
                                    );
                                    if (!played && context.mounted) {
                                      ScaffoldMessenger.of(
                                        context,
                                      ).showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            copy.feedbackSoundUnavailable,
                                          ),
                                        ),
                                      );
                                    }
                                  },
                                  icon: const Icon(Icons.play_arrow_rounded),
                                  label: Text(copy.feedbackSoundPreview),
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                      if (openTrainingSetup case final openSetup?)
                        BvSheetOption(
                          icon: Icons.tune_rounded,
                          label: copy.setupTitle,
                          onTap: () => openSetup(context),
                        ),
                      if (openTrainingReminder case final openReminder?)
                        BvSheetOption(
                          icon: Icons.notifications_none_rounded,
                          label: copy.reminderTitle,
                          color: Theme.of(context).colorScheme.tertiary,
                          onTap: () => openReminder(context),
                        ),
                      if (openPremium case final open?)
                        BvSheetOption(
                          icon: Icons.workspace_premium_rounded,
                          label: copy.premiumTitle,
                          color: const Color(0xffd97706),
                          onTap: () => open(context),
                        ),
                      BvSheetOption(
                        icon: Icons.inventory_2_outlined,
                        label: copy.backupTitle,
                        color: Theme.of(context).colorScheme.secondary,
                        onTap: () => openBackup(context),
                      ),
                      if (brainvolveCloudConfigured)
                        if (CloudAccount.instance case final cloud?)
                          BvSheetOption(
                            icon: Icons.cloud_outlined,
                            label: copy.cloudTitle,
                            color: Theme.of(context).colorScheme.primary,
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => CloudScreen(account: cloud),
                              ),
                            ),
                          ),
                      BvSheetOption(
                        icon: Icons.movie_outlined,
                        label: copy.settingsWelcome,
                        color: Theme.of(context).colorScheme.primary,
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            fullscreenDialog: true,
                            builder: (film) => WelcomeFilm(
                              onDone: () => Navigator.of(film).pop(),
                            ),
                          ),
                        ),
                      ),
                      BvSheetOption(
                        icon: Icons.favorite_outline_rounded,
                        label: copy.settingsCredits,
                        color: const Color(0xffdb2777),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const CreditsScreen(),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _choice({
    required String label,
    required bool selected,
    required SettingsChange change,
  }) => ChoiceChip(
    label: Text(label),
    selected: selected,
    onSelected: controller.busy
        ? null
        : (on) {
            if (on) controller.change(change);
          },
  );

  Widget _group(
    BuildContext context,
    String title,
    List<Widget> actions, {
    String? help,
  }) => Card(
    margin: const EdgeInsets.only(bottom: 10),
    child: Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: Text(
              title,
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
            ),
          ),
          if (help != null) ...[const SizedBox(height: 4), Text(help)],
          const SizedBox(height: 7),
          Wrap(spacing: 8, runSpacing: 5, children: actions),
        ],
      ),
    ),
  );
}
