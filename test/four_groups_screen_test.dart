import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/games/language/four_groups_content.dart';
import 'package:cognivia/games/language/four_groups_screen.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Vietnamese practice at 200% and 320 px finds both groups', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final store = MemorySqlStore(NativeDatabase.memory());
    addTearDown(store.close);
    await tester.binding.setSurfaceSize(const Size(320, 2600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    const locale = Locale('vi');
    final copy = lookupAppLocalizations(locale);
    await tester.pumpWidget(
      MaterialApp(
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: ThemeData.dark(),
        home: FourGroupsScreen(initialSeed: 61, store: store),
      ),
    );
    await tester.pumpAndSettle();
    await tap(tester, find.text(copy.tutorial));
    expect(find.text(copy.languageContentReview), findsOneWidget);
    for (final group in fourGroupsVietnamese.first.take(2)) {
      for (final word in group.words) {
        await tap(tester, find.bySemanticsLabel(word));
      }
      await tap(tester, find.text(copy.fourGroupsSubmit));
    }
    expect(
      find.text(fourGroupsVietnamese.first.first.name.toUpperCase()),
      findsOneWidget,
    );
    expect(find.text(copy.fourGroupsFoundGroup), findsOneWidget);
    expect(tester.takeException(), isNull);
    semantics.dispose();
  });
}

Future<void> tap(WidgetTester tester, Finder control) async {
  await tester.ensureVisible(control.first);
  await tester.tap(control.first);
  await tester.pumpAndSettle();
}
