import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/games/multitasking/split_attention_screen.dart';
import 'package:cognivia/games/speed/color_rush_screen.dart';
import 'package:cognivia/games/multitasking/split_attention_rules.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Vietnamese practice at 200% reads both zones', (tester) async {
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
        home: SplitAttentionScreen(initialSeed: 61, store: store),
      ),
    );
    await tester.pumpAndSettle();
    await tap(tester, find.text(copy.tutorial));
    await tap(tester, find.text(copy.timedChoiceStart));
    String name(RushCategory c) => categoryName(copy, c);
    expect(
      find.bySemanticsLabel(
        copy.splitAttentionItem(
          name(RushCategory.amberCircle),
          name(RushCategory.greenTriangle),
        ),
      ),
      findsOneWidget,
    );
    Finder option(SplitAnswer a) => find.bySemanticsLabel(
      copy.colorRushOption(a.index + 1, answerName(copy, a)),
    );
    await tap(tester, option(SplitAnswer.left));
    await tester.sendKeyEvent(LogicalKeyboardKey.digit2);
    await tester.pumpAndSettle();
    await tap(tester, option(SplitAnswer.neither));
    expect(find.text(copy.timedChoiceReview(3, 0, 0)), findsOneWidget);
    expect(await store.activeSplitAttention(), isNull);
    expect(tester.takeException(), isNull);
    semantics.dispose();
  });
}

Future<void> tap(WidgetTester tester, Finder control) async {
  await tester.ensureVisible(control);
  await tester.tap(control);
  await tester.pumpAndSettle();
}
