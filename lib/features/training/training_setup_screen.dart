import 'package:flutter/material.dart';

import '../../core/storage/app_settings.dart';
import '../../games/framework/game_definition.dart';
import '../../l10n/generated/app_localizations.dart';
import '../settings/settings_controller.dart';
import 'training_preferences.dart';
import 'training_suggestion_card.dart';

class TrainingSetupScreen extends StatelessWidget {
  const TrainingSetupScreen({
    super.key,
    required this.controller,
    required this.openGame,
    required this.openAssessment,
    this.openTrainingReminder,
  });

  final SettingsController controller;
  final Widget Function(GameDefinition) openGame;
  final ValueChanged<BuildContext> openAssessment;
  final ValueChanged<BuildContext>? openTrainingReminder;

  Future<void> _finish(BuildContext context) async {
    await controller.change(const SettingsChange(trainingSetupSeen: true));
    if (context.mounted && controller.available) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) {
      final copy = AppLocalizations.of(context);
      final values = controller.values;
      final finish = controller.busy ? null : () => _finish(context);
      return Scaffold(
        appBar: AppBar(title: Text(copy.setupTitle)),
        body: SafeArea(
          bottom: false,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                children: [
                  Text(copy.setupIntro),
                  const SizedBox(height: 14),
                  if (controller.busy)
                    LinearProgressIndicator(
                      semanticsLabel: copy.settingsSaving,
                    ),
                  if (!controller.available) ...[
                    Semantics(
                      liveRegion: true,
                      child: Text(copy.settingsUnavailable),
                    ),
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: TextButton(
                        onPressed: controller.busy ? null : controller.retry,
                        child: Text(copy.settingsRetry),
                      ),
                    ),
                  ],
                  _options(
                    context,
                    copy.language,
                    AppLanguage.values,
                    values.language,
                    (option) => switch (option) {
                      AppLanguage.system => copy.settingsSystem,
                      AppLanguage.english => copy.english,
                      AppLanguage.vietnamese => copy.vietnamese,
                    },
                    (option) => SettingsChange(language: option),
                  ),
                  _options(
                    context,
                    copy.setupGoal,
                    TrainingGoal.values,
                    values.trainingGoal,
                    (option) => option.label(copy),
                    (option) => SettingsChange(trainingGoal: option),
                  ),
                  _options(
                    context,
                    copy.setupDuration,
                    TrainingDuration.values,
                    values.trainingDuration,
                    (option) => option.label(copy),
                    (option) => SettingsChange(trainingDuration: option),
                  ),
                  Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: ExpansionTile(
                      leading: const Icon(Icons.accessibility_new_rounded),
                      title: Text(copy.setupAccessibility),
                      childrenPadding: const EdgeInsets.only(bottom: 8),
                      children: [
                        _options(
                          context,
                          copy.settingsTextSize,
                          AppTextSize.values,
                          values.textSize,
                          (option) => switch (option) {
                            AppTextSize.system => copy.settingsSystem,
                            AppTextSize.comfortable => copy.settingsComfortable,
                            AppTextSize.large => copy.settingsLarge,
                          },
                          (option) => SettingsChange(textSize: option),
                        ),
                        SwitchListTile(
                          title: Text(copy.settingsContrast),
                          value:
                              values.highContrast ||
                              MediaQuery.highContrastOf(context),
                          onChanged:
                              controller.busy ||
                                  MediaQuery.highContrastOf(context)
                              ? null
                              : (enabled) => controller.change(
                                  SettingsChange(highContrast: enabled),
                                ),
                        ),
                        SwitchListTile(
                          title: Text(copy.settingsMotion),
                          value: values.reduceMotion,
                          onChanged: controller.busy
                              ? null
                              : (enabled) => controller.change(
                                  SettingsChange(reduceMotion: enabled),
                                ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text(copy.setupScoreHelp),
                  ),
                  TrainingSuggestionCard(settings: values, openGame: openGame),
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: OutlinedButton.icon(
                      onPressed: () => openAssessment(context),
                      icon: const Icon(Icons.fact_check_outlined),
                      label: Text(copy.addAssessmentTitle),
                    ),
                  ),
                  if (openTrainingReminder case final openReminder?)
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: OutlinedButton.icon(
                        onPressed: () => openReminder(context),
                        icon: const Icon(Icons.notifications_none_rounded),
                        label: Text(copy.reminderTitle),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        bottomNavigationBar: Material(
          elevation: 2,
          child: SafeArea(
            top: false,
            child: Center(
              heightFactor: 1,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                  child: SizedBox(
                    width: double.infinity,
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        FilledButton(
                          onPressed: finish,
                          child: Text(copy.setupDone),
                        ),
                        if (!values.trainingSetupSeen)
                          TextButton(
                            onPressed: finish,
                            child: Text(copy.setupSkip),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    },
  );

  Widget _options<T>(
    BuildContext context,
    String title,
    List<T> options,
    T selected,
    String Function(T) label,
    SettingsChange Function(T) change,
  ) => Padding(
    padding: const EdgeInsets.fromLTRB(0, 5, 0, 13),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(title, style: Theme.of(context).textTheme.titleMedium),
        ),
        const SizedBox(height: 4),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final option in options)
              ChoiceChip(
                label: Text(label(option)),
                selected: option == selected,
                onSelected: controller.busy
                    ? null
                    : (enabled) {
                        if (enabled) controller.change(change(option));
                      },
              ),
          ],
        ),
      ],
    ),
  );
}
