import 'package:cognivia/app/cognivia_app.dart';
import 'package:cognivia/core/storage/app_settings.dart';
import 'package:cognivia/core/storage/backup_files_native.dart';
import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Every interface language with a translation opens Home and every tab on
/// a small phone at 150% text without layout errors (Arabic and Urdu run
/// right to left).
void main() {
  test('devices in an untranslated language get English', () {
    const supported = AppLocalizations.supportedLocales;
    expect(
      resolveAppLocale(const [Locale('xx')], supported),
      const Locale('en'),
    );
    expect(resolveAppLocale(null, supported), const Locale('en'));
    expect(
      resolveAppLocale(const [
        Locale('xx'),
        Locale('de'),
      ], supported).languageCode,
      'de',
    );
    expect(
      resolveAppLocale(const [Locale('pt', 'BR')], supported).languageCode,
      'pt',
    );
  });

  final languages = [
    for (final language in AppLanguage.values)
      if (language.locale != null &&
          AppLocalizations.supportedLocales.any(
            (l) => l.languageCode == language.locale!.languageCode,
          ))
        language,
  ];

  for (final language in languages) {
    testWidgets('${language.code} opens every tab at 360 px and 150% text', (
      tester,
    ) async {
      final store = MemorySqlStore(NativeDatabase.memory());
      addTearDown(store.close);
      await tester.binding.setSurfaceSize(const Size(360, 780));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      tester.platformDispatcher.textScaleFactorTestValue = 1.5;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await store.updateSettings(SettingsChange(language: language));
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
          settingsStore: store,
          historyStore: store,
          gardenStore: store,
          trainingProgressStore: store,
          dailyTrainingStore: store,
          backupStore: store,
          backupFiles: platformBackupFiles(),
        ),
      );
      bool applied() {
        final bar = find.byType(NavigationBar);
        return bar.evaluate().isNotEmpty &&
            Localizations.localeOf(tester.element(bar)).languageCode ==
                language.locale!.languageCode;
      }

      for (var i = 0; i < 100 && !applied(); i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await tester.pumpAndSettle();
      }
      final context = tester.element(find.byType(NavigationBar));
      expect(
        Localizations.localeOf(context).languageCode,
        language.locale!.languageCode,
      );
      final destinations = find.descendant(
        of: find.byType(NavigationBar),
        matching: find.byType(NavigationDestination),
      );
      for (var tab = 0; tab < destinations.evaluate().length; tab++) {
        await tester.tap(destinations.at(tab));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: 'tab $tab');
      }
    });
  }
}
