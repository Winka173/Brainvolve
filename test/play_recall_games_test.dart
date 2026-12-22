import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/games/framework/play/play.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/play_games.dart';
import 'support/recall_games.dart';

/// Every look, hide, answer game through its real screen.
/// ONLY=MEM04 (--dart-define) limits the run.
void main() {
  late MemorySqlStore store;
  setUp(() => store = MemorySqlStore(NativeDatabase.memory()));
  tearDown(() => store.close());

  const only = String.fromEnvironment('ONLY');
  final ids = only.isEmpty ? recallGames : only.split(',');

  PlayFrame frame(WidgetTester tester) =>
      tester.widget<PlayFrame>(find.byType(PlayFrame));
  // Nothing scrolls: the whole board is on the screen.
  void fits(WidgetTester tester) => expect(
    tester
        .state<ScrollableState>(
          find
              .descendant(
                of: find.byType(PlayFrame),
                matching: find.byType(Scrollable),
              )
              .first,
        )
        .position
        .maxScrollExtent,
    lessThan(1),
  );

  for (final id in ids) {
    final game = gameOf(id);

    testWidgets('$id shows, hides, asks and judges', (tester) async {
      for (final tier in const [0, 2]) {
        for (final right in const [true, false]) {
          await store.close();
          store = MemorySqlStore(NativeDatabase.memory());
          await tester.pumpWidget(const SizedBox());
          await openGame(tester, game, store, tier: tier);
          fits(tester);
          await toRecall(tester);
          fits(tester);
          await recall(tester, right: right, midway: () async => fits(tester));
          fits(tester);
          expect((await savedRun(tester))!.correct, right);
          expect(frame(tester).verdict, right);
          expect(frame(tester).said, isNotEmpty);
          expect(tester.takeException(), isNull, reason: '$tier $right');
        }
      }
    });

    testWidgets('$id fits 320 px in every language', (tester) async {
      for (final locale in AppLocalizations.supportedLocales) {
        final view = PlayView(
          locale: locale,
          size: const Size(320, 640),
          brightness: Brightness.dark,
        );
        await openGame(tester, game, store, view: view);
        await begin(tester, view.copy.tutorial);
        await toRecall(tester);
        expect(find.byType(PlayFrame), findsOneWidget, reason: '$locale');
        expect(tester.takeException(), isNull, reason: '$locale');
      }
    });

    testWidgets('$id holds up large, high contrast, sideways and wide', (
      tester,
    ) async {
      for (final (size, text, high) in const [
        (Size(320, 640), 2.0, true),
        (Size(320, 640), 1.0, false),
        (Size(360, 760), 2.0, false),
        (Size(740, 340), 1.0, false),
        (Size(740, 340), 2.0, false),
        (Size(1180, 820), 1.0, true),
      ]) {
        final view = PlayView(
          locale: const Locale('de'),
          size: size,
          text: text,
          highContrast: high,
        );
        await tester.pumpWidget(const SizedBox());
        await store.close();
        store = MemorySqlStore(NativeDatabase.memory());
        await openGame(tester, game, store, view: view, tier: 2);
        await toRecall(tester);
        await recall(tester, right: false);
        expect(frame(tester).verdict, isFalse);
        expect(tester.takeException(), isNull, reason: '$size x$text');
      }
    });

    testWidgets('$id meets the tap target and label guidelines', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      const view = PlayView(size: Size(360, 760));
      await openGame(tester, game, store, view: view, tier: 0);
      await toRecall(tester);
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      handle.dispose();
    });
  }
}
