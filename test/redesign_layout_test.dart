import 'package:cognivia/app/cognivia_app.dart';
import 'package:cognivia/app/primary_navigation.dart';
import 'package:cognivia/core/design/cognivia_theme.dart';
import 'package:cognivia/core/storage/app_settings.dart';
import 'package:cognivia/core/storage/backup_files.dart';
import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/features/library/game_library_screen.dart';
import 'package:cognivia/features/modes/modes_screen.dart';
import 'package:cognivia/features/purchases/paywall_screen.dart';
import 'package:cognivia/features/purchases/premium_access.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// The redesigned screens at the hardest supported layout: 320 px wide,
/// 200% text, Vietnamese, in dark and high-contrast themes.
void main() {
  Future<void> setUpView(WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  }

  testWidgets('Vietnamese bottom labels stay on one line at 200% text', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.runAsync(() async {
      // Measure with the app's real fonts.
      await (FontLoader(
        'Nunito',
      )..addFont(rootBundle.load('assets/fonts/Nunito-Variable.ttf'))).load();
      await (FontLoader(
        'Baloo 2',
      )..addFont(rootBundle.load('assets/fonts/Baloo2-Variable.ttf'))).load();
    });
    const empty = SizedBox.shrink();
    final copy = lookupAppLocalizations(const Locale('vi'));
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('vi'),
        theme: cogniviaTheme(Brightness.light),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: PrimaryNavigation(
          home: empty,
          train: () => empty,
          games: () => empty,
          insights: () => empty,
          journey: () => empty,
        ),
      ),
    );
    final journey = find.text(copy.journeyTitle);
    for (final width in [350.0, 390.0, 768.0]) {
      tester.view.physicalSize = Size(width, 900);
      await tester.pumpAndSettle();
      await tester.tap(journey);
      await tester.pumpAndSettle();

      final labels = [
        copy.navHome,
        copy.navTrain,
        copy.gameLibrary,
        copy.navInsights,
        copy.journeyTitle,
      ];
      for (final (i, label) in labels.indexed) {
        final finder = find.text(label);
        final paragraph = tester.renderObject<RenderParagraph>(finder);
        final boxes = paragraph.getBoxesForSelection(
          TextSelection(baseOffset: 0, extentOffset: label.length),
        );
        expect(
          boxes.map((box) => box.top).toSet(),
          hasLength(1),
          reason:
              '$label at $width px (${paragraph.size}, '
              'intrinsic width ${paragraph.getMaxIntrinsicWidth(80)})',
        );
        expect(
          tester.getTopLeft(finder).dx,
          greaterThanOrEqualTo(width * i / 5),
        );
        expect(
          tester.getTopRight(finder).dx,
          lessThanOrEqualTo(width * (i + 1) / 5),
        );
      }
      expect(tester.takeException(), isNull);
    }
  });

  for (final (label, highContrast) in [
    ('dark', false),
    ('high contrast', true),
  ]) {
    testWidgets('home lays out at 320 px and 200% text, $label', (
      tester,
    ) async {
      await setUpView(tester);
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          FakeAccessibilityFeatures(highContrast: highContrast);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      final store = MemorySqlStore(NativeDatabase.memory());
      addTearDown(store.close);
      await store.updateSettings(
        const SettingsChange(
          language: AppLanguage.vietnamese,
          appearance: AppAppearance.dark,
        ),
      );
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
          dailyChallengeStore: store,
          backupStore: store,
          backupFiles: _NoFiles(),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.bySemanticsLabel('Chơi Ô nhớ vị trí'), findsOneWidget);
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -3000));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('library, modes and paywall lay out at 320 px and 200% text', (
    tester,
  ) async {
    await setUpView(tester);
    final access = PremiumAccess(
      gateway: const UnavailablePurchaseGateway(),
      cache: _NoCache(),
    );
    for (final screen in <Widget>[
      GameLibraryScreen(openGame: (_) => const SizedBox()),
      ModesScreen(entries: (copy) => _entries(copy)),
      PaywallScreen(access: access),
      const PremiumGameLockedScreen(game: GameDefinition.numberRecall),
    ]) {
      await tester.pumpWidget(
        MaterialApp(
          key: ValueKey(screen.runtimeType),
          locale: const Locale('vi'),
          theme: cogniviaTheme(Brightness.dark),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: screen,
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: '${screen.runtimeType}');
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -4000));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: '${screen.runtimeType}');
    }
  });
}

List<ModeEntry> _entries(AppLocalizations copy) => [
  for (final (icon, title) in [
    (Icons.bolt_rounded, copy.modesTitle),
    (Icons.all_inclusive_rounded, copy.premiumTitle),
  ])
    (icon: icon, title: title, subtitle: copy.premiumIntro, open: (_) {}),
];

final class _NoCache implements EntitlementCache {
  @override
  Future<PremiumEntitlement?> loadEntitlement() async => null;

  @override
  Future<void> saveEntitlement(PremiumEntitlement? entitlement) async {}
}

final class _NoFiles implements BackupFiles {
  @override
  Future<Uint8List?> pick() async => null;

  @override
  Future<bool> save(
    Uint8List bytes, {
    LocalExportFile file = LocalExportFile.backup,
    int? part,
  }) async => false;
}
