import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/games/spatial/mirror_image_rules.dart';
import 'package:cognivia/games/spatial/mirror_image_screen.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/play_games.dart';

void main() {
  testWidgets(
    'Vietnamese at 200% exposes the axis, symbol locations and coordinate review',
    (tester) async {
      final semantics = tester.ensureSemantics();
      final store = MemorySqlStore(NativeDatabase.memory());
      addTearDown(store.close);
      await tester.binding.setSurfaceSize(const Size(320, 820));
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
          home: MirrorImageScreen(initialSeed: 61, store: store),
        ),
      );
      await tester.pumpAndSettle();
      await _tap(tester, find.text(copy.tutorial));
      final puzzle = MirrorImageDeck.practice().puzzles.first;
      expect(
        find.text(copy.mirrorImageAxis(copy.mirrorImageVertical)),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel(
          RegExp(copy.mirrorImageMark(copy.mirrorImageCircle, 1, 1)),
        ),
        findsAtLeastNWidgets(1),
      );
      await _tap(
        tester,
        spoken(copy.mirrorImageOption(puzzle.answerIndex + 1)),
      );
      expect(
        spoken(copy.mirrorImageCorrect(puzzle.answerIndex + 1)),
        findsWidgets,
      );
      expect(
        spoken(copy.mirrorImageMapping(copy.mirrorImageCircle, 1, 1, 1, 4)),
        findsOneWidget,
      );
      await _tap(tester, find.text(copy.sequenceNextRound));
      expect(
        find.text(copy.mirrorImageAxis(copy.mirrorImageHorizontal)),
        findsOneWidget,
      );
      expect(await store.activeMirrorImage(), isNull);
      expect(tester.takeException(), isNull);
      semantics.dispose();
    },
  );
}

Future<void> _tap(WidgetTester tester, Finder control) async {
  await tester.ensureVisible(control);
  await tester.tap(control);
  await tester.pumpAndSettle();
}
