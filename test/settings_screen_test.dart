import 'package:cognivia/app/cognivia_app.dart';
import 'package:cognivia/core/storage/app_settings.dart';
import 'package:cognivia/core/storage/backup_files_native.dart';
import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/features/welcome/welcome_film.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('the intro plays again from settings and returns there', (
    tester,
  ) async {
    final store = MemorySqlStore(NativeDatabase.memory());
    addTearDown(store.close);
    await _open(tester, store);
    await _openSettings(tester);
    await tester.scrollUntilVisible(find.text('Watch the intro'), 150);
    await _press(tester, 'Watch the intro');
    expect(find.byType(WelcomeFilm), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('welcome-skip')));
    await tester.pumpAndSettle();
    expect(find.byType(WelcomeFilm), findsNothing);
    expect(find.text('Watch the intro'), findsOneWidget);
  });

  testWidgets('optional sounds preview and stop with the persisted switch', (
    tester,
  ) async {
    final store = MemorySqlStore(NativeDatabase.memory());
    addTearDown(store.close);
    const audio = MethodChannel('cognivia/audio');
    final calls = <MethodCall>[];
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(audio, (call) async {
      calls.add(call);
      return call.method == 'play' ? true : null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(audio, null));
    await _open(tester, store);
    await _openSettings(tester);
    await tester.scrollUntilVisible(find.text('Game sounds'), 150);
    expect(find.text('Preview sound'), findsNothing);
    await _press(tester, 'Game sounds');
    await tester.scrollUntilVisible(find.text('Preview sound'), 120);
    await _press(tester, 'Preview sound');
    expect(calls.last.method, 'play');
    expect(calls.last.arguments, 'correct');
    expect((await store.readSettings()).soundEffects, isTrue);
    await _press(tester, 'Game sounds');
    expect(calls.last.method, 'stop');
    expect((await store.readSettings()).soundEffects, isFalse);
  });

  testWidgets('a scrolled page keeps its place while a choice is saved', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final store = MemorySqlStore(NativeDatabase.memory());
    addTearDown(store.close);
    await _open(tester, store, settings: _SlowSettings(store));
    await _openSettings(tester);
    await tester.scrollUntilVisible(find.text('Appearance'), 150);
    await tester.ensureVisible(find.text('Appearance'));
    await tester.pump();
    await tester.drag(find.byType(ListView).last, const Offset(0, 90));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Appearance'));
    await tester.pumpAndSettle();
    // The sheet has the same title, so the row is the first one.
    final row = find.text('Appearance').first;
    final before = tester.getTopLeft(row).dy;
    await tester.tap(find.text('Dark'));
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 60));
      expect(tester.getTopLeft(row).dy, closeTo(before, 1));
    }
    await tester.pumpAndSettle();
    expect((await store.readSettings()).appearance, AppAppearance.dark);
  });

  testWidgets('settings update the app shell and persist across a new app', (
    tester,
  ) async {
    final store = MemorySqlStore(NativeDatabase.memory());
    addTearDown(store.close);
    await _open(tester, store);
    await _openSettings(tester);
    final en = lookupAppLocalizations(const Locale('en'));
    final vi = lookupAppLocalizations(const Locale('vi'));
    await _press(tester, en.language);
    await tester.enterText(find.byType(TextField), 'viet');
    await tester.pumpAndSettle();
    expect(find.text('Deutsch'), findsNothing);
    await _press(tester, en.vietnamese);
    await _press(tester, vi.settingsAppearance);
    await _press(tester, vi.settingsDark);
    await _press(tester, vi.settingsTextSize);
    await _press(tester, vi.settingsLarge);
    await _press(tester, vi.settingsMotion);
    final settings = await store.readSettings();
    expect(settings.language, AppLanguage.vietnamese);
    expect(settings.appearance, AppAppearance.dark);
    expect(settings.reduceMotion, isTrue);
    expect(settings.textSize, AppTextSize.large);
    await tester.pumpWidget(const SizedBox());
    await _open(tester, store);
    expect(find.byTooltip(vi.settingsTitle), findsOneWidget);
    final context = tester.element(find.byTooltip(vi.settingsTitle));
    expect(Theme.of(context).brightness, Brightness.dark);
    expect(MediaQuery.textScalerOf(context).scale(20), 26);
    expect(MediaQuery.disableAnimationsOf(context), isTrue);
  });

  testWidgets('system text scaling and motion preferences are never reduced', (
    tester,
  ) async {
    final store = MemorySqlStore(NativeDatabase.memory());
    addTearDown(store.close);
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(
          disableAnimations: true,
          highContrast: true,
        );
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await store.updateSettings(
      const SettingsChange(textSize: AppTextSize.comfortable),
    );
    await _open(tester, store);
    await _openSettings(tester);
    final context = tester.element(find.byType(Scaffold).last);
    final deviceTextSize = MediaQueryData.fromView(
      tester.view,
    ).textScaler.scale(20);
    expect(MediaQuery.textScalerOf(context).scale(20), deviceTextSize);
    expect(MediaQuery.disableAnimationsOf(context), isTrue);
    expect(MediaQuery.highContrastOf(context), isTrue);
    final theme = Theme.of(context);
    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(theme.colorScheme, app.highContrastTheme!.colorScheme);
    await tester.scrollUntilVisible(find.text('High contrast'), 140);
    final contrast = tester.widget<SwitchListTile>(
      find.widgetWithText(SwitchListTile, 'High contrast'),
    );
    expect(contrast.value, isTrue);
    expect(contrast.onChanged, isNull);
    await tester.scrollUntilVisible(find.text('Reduce motion'), 150);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}

/// Takes as long to save as a phone does, so the page is seen while busy.
class _SlowSettings implements AppSettingsStore {
  _SlowSettings(this.store);
  final AppSettingsStore store;

  @override
  Future<AppSettings> readSettings() => store.readSettings();

  @override
  Future<AppSettings> updateSettings(SettingsChange change) async {
    await Future<void>.delayed(const Duration(milliseconds: 100));
    return store.updateSettings(change);
  }
}

Future<void> _press(WidgetTester tester, String text) async {
  final node = find.text(text);
  await tester.ensureVisible(node);
  await tester.pump();
  await tester.tap(node);
  await tester.pumpAndSettle();
}

Future<void> _open(
  WidgetTester tester,
  MemorySqlStore store, {
  AppSettingsStore? settings,
}) async {
  await tester.pumpWidget(
    CogniviaApp(
      sessionStore: store,
      logicStore: store,
      colorStore: store,
      additionStore: store,
      additionAssessmentStore: store.additionAssessment,
      rotationStore: store,
      reactionStore: store,
      wordStore: store,
      waterStore: store,
      patternStore: store,
      expansionStore: store,
      dualStore: store,
      settingsStore: settings ?? store,
      historyStore: store,
      gardenStore: store,
      trainingProgressStore: store,
      dailyTrainingStore: store,
      backupStore: store,
      backupFiles: platformBackupFiles(),
    ),
  );
  await tester.pumpAndSettle();
}

/// The app reads a real database; under a busy full suite the first read
/// can land after pumpAndSettle, so wait (bounded) until [finder] appears.
Future<void> _settle(WidgetTester tester, Finder finder) async {
  for (var i = 0; i < 100 && finder.evaluate().isEmpty; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pumpAndSettle();
  }
}

Future<void> _openSettings(WidgetTester tester) async {
  await _settle(tester, find.byTooltip('Settings'));
  await tester.tap(find.byTooltip('Settings'));
  await tester.pumpAndSettle();
  await _settle(tester, find.byType(Scaffold));
}
