import 'package:cognivia/features/library/skill_screen.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('every skill has its own about text in both languages', () {
    for (final locale in const [Locale('en'), Locale('vi')]) {
      final copy = lookupAppLocalizations(locale);
      final texts = {for (final s in SkillAxis.values) skillAbout(copy, s)};
      expect(texts, hasLength(SkillAxis.values.length));
    }
  });

  testWidgets('the skill page explains the skill at 200% text', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('vi'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: const TextScaler.linear(2)),
          child: child!,
        ),
        home: SkillScreen(
          skill: SkillAxis.logic,
          openGame: (_) => const SizedBox(),
          premiumUnlocked: false,
        ),
      ),
    );
    await tester.pump();
    final copy = lookupAppLocalizations(const Locale('vi'));
    await tester.scrollUntilVisible(
      find.text(copy.skillAboutNote),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text(copy.skillAboutLogic), findsOneWidget);
    expect(find.text(copy.skillAboutNote), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
