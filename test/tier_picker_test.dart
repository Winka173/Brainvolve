import 'package:cognivia/games/framework/tier_picker.dart';
import 'package:cognivia/games/spatial/mental_rotation_rules.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('tiers are labelled in enum order and lock with storage', (
    tester,
  ) async {
    final copy = lookupAppLocalizations(const Locale('vi'));
    final picked = <RotationTier>[];
    Future<void> pump({required bool locked}) => tester.pumpWidget(
      MaterialApp(
        locale: const Locale('vi'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: TierPicker(
            values: RotationTier.values,
            selected: RotationTier.standard,
            locked: locked,
            onSelected: picked.add,
          ),
        ),
      ),
    );
    await pump(locked: false);
    expect(find.text(copy.difficulty), findsOneWidget);
    final chips = tester.widgetList<ChoiceChip>(find.byType(ChoiceChip));
    expect(
      [for (final chip in chips) (chip.label as Text).data],
      [copy.starter, copy.standard, copy.advanced],
    );
    expect([for (final chip in chips) chip.selected], [false, true, false]);
    await tester.tap(find.text(copy.advanced));
    await pump(locked: true);
    await tester.tap(find.text(copy.starter));
    expect(picked, [RotationTier.advanced]);
  });
}
