import 'package:cognivia/core/storage/app_settings.dart';
import 'package:cognivia/features/settings/settings_controller.dart';
import 'package:cognivia/features/training/training_preferences.dart';
import 'package:cognivia/features/training/training_setup_screen.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('target and goal favor free references with distinct rules', () {
    expect(
      preferredGame(TrainingGoal.logic, TrainingDuration.brief),
      GameDefinition.matrix,
    );
    expect(
      preferredGame(TrainingGoal.logic, TrainingDuration.regular),
      GameDefinition.logic,
    );
    for (final goal in TrainingGoal.values) {
      for (final duration in TrainingDuration.values) {
        expect(preferredGame(goal, duration).access, GameAccess.free);
      }
    }
  });

  testWidgets('Vietnamese setup remains optional and usable at 200 percent', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 700);
    addTearDown(tester.view.reset);
    final store = _Settings();
    final controller = SettingsController(store);
    addTearDown(controller.dispose);
    await controller.load();
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('vi'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: const TextScaler.linear(2)),
          child: child!,
        ),
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => TrainingSetupScreen(
                    openAssessment: (_) {},
                    controller: controller,
                    openGame: (game) =>
                        Scaffold(appBar: AppBar(), body: Text(game.id)),
                  ),
                ),
              ),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    final copy = AppLocalizations.of(
      tester.element(find.byType(TrainingSetupScreen)),
    );
    final skip = find.text(copy.setupSkip).hitTestable();
    expect(skip, findsOneWidget);
    final goal = find.text(copy.skillLogic);
    await tester.scrollUntilVisible(goal, 230);
    await tester.pumpAndSettle();
    await tester.tap(goal);
    await tester.pumpAndSettle();
    final target = find.text(copy.setupMinutes(3));
    await tester.scrollUntilVisible(target, 230);
    await tester.pumpAndSettle();
    await tester.tap(target);
    await tester.pumpAndSettle();
    final recommended = find.text(copy.patternPlay);
    await tester.scrollUntilVisible(recommended, 230);
    await tester.pumpAndSettle();
    await tester.tap(recommended);
    await tester.pumpAndSettle();
    expect(find.text(GameDefinition.matrix.id), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tester.tap(skip);
    await tester.pumpAndSettle();
    expect(find.text('Open'), findsOneWidget);
    expect(store.values.trainingGoal, TrainingGoal.logic);
    expect(store.values.trainingDuration, TrainingDuration.brief);
    expect(store.values.trainingSetupSeen, isTrue);
    expect(tester.takeException(), isNull);
  });
}

class _Settings implements AppSettingsStore {
  AppSettings values = const AppSettings();

  @override
  Future<AppSettings> readSettings() async => values;

  @override
  Future<AppSettings> updateSettings(SettingsChange change) async =>
      values = values.apply(change);
}
