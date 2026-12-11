import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/games/multitasking/memory_reaction_rules.dart';
import 'package:cognivia/games/multitasking/memory_reaction_screen.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Vietnamese practice at 200% reacts and recalls', (tester) async {
    final semantics = tester.ensureSemantics();
    final store = MemorySqlStore(NativeDatabase.memory());
    addTearDown(store.close);
    await tester.binding.setSurfaceSize(const Size(320, 1000));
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
        home: MemoryReactionScreen(initialSeed: 61, store: store),
      ),
    );
    await tester.pumpAndSettle();
    await tap(tester, find.text(copy.tutorial));
    await tap(tester, find.text(copy.timedChoiceStart));
    await tap(
      tester,
      find.bySemanticsLabel(copy.colorRushOption(1, copy.directionRushLeft)),
    );
    await tester.sendKeyEvent(LogicalKeyboardKey.digit2);
    await tester.pumpAndSettle();
    expect(find.text(copy.memoryReactionRecall(2)), findsOneWidget);
    await tap(
      tester,
      find.bySemanticsLabel(
        copy.colorRushOption(
          RushCategory.blueSquare.index + 1,
          copy.colorRushBlueSquare,
        ),
      ),
    );
    expect(find.text(copy.timedChoiceReview(3, 0, 0)), findsOneWidget);
    expect(await store.activeMemoryReaction(), isNull);
    expect(tester.takeException(), isNull);
    semantics.dispose();
  });
}

Future<void> tap(WidgetTester tester, Finder control) async {
  await tester.ensureVisible(control);
  await tester.tap(control);
  await tester.pumpAndSettle();
}
