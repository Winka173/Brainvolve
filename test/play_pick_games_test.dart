import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/games/framework/choice_run.dart';
import 'package:cognivia/games/framework/play/play.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/play_games.dart';

/// Every "pick one" game on the shared play frame, through its real screen.
/// ONLY=PAT02,LAN03 (--dart-define) limits the run.
void main() {
  late MemorySqlStore store;
  setUp(() => store = MemorySqlStore(NativeDatabase.memory()));
  tearDown(() => store.close());
  Future<void> fresh() async {
    await store.close();
    store = MemorySqlStore(NativeDatabase.memory());
  }

  const only = String.fromEnvironment('ONLY');
  final ids = only.isEmpty ? pickGames : only.split(',');

  for (final id in ids) {
    final game = gameOf(id);

    testWidgets('$id plays through and keeps its score', (tester) async {
      await openGame(tester, game, store);
      final copy = const PlayView().copy;
      await begin(tester, copy.start);
      final rounds = (await savedRun(tester))!.roundCount;
      final missed = rounds > 2 ? 1 : 0;
      for (var round = 0; round < rounds; round++) {
        expect((await savedRun(tester))!.round, round);
        final right = round != missed;
        await solve(tester, right: right);
        final frame = tester.widget<PlayFrame>(find.byType(PlayFrame));
        expect(frame.verdict, right);
        expect(frame.said, isNotEmpty);
        if (!right) {
          final looks = [
            for (final piece in tester.widgetList<PlayPiece>(pieces()))
              piece.look,
          ];
          expect(looks, contains(PieceLook.wrong));
          expect(looks, contains(PieceLook.answer));
          // Waits for the player.
          await settle(tester, 2500);
          expect((await savedRun(tester))!.round, round);
          await tapText(tester, frame.next!.label);
        } else {
          await settle(tester, 1500);
        }
      }
      expect(find.byType(PlayResult), findsOneWidget);
      final saved = (await savedRun(tester, latest: true))!;
      expect(saved.complete, isTrue);
      expect(saved.points, lessThan(100));
      if (saved is MarkedRun) {
        expect((saved as MarkedRun).marks, [
          for (var round = 0; round < rounds; round++) round != missed,
        ]);
      }
      expect(find.text('${rounds - 1}/$rounds'), findsOneWidget);
      expect(tester.takeException(), isNull);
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
        expect(pieces(), findsWidgets, reason: '$locale');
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
        for (final tier in const [0, 2]) {
          final view = PlayView(
            locale: const Locale('de'),
            size: size,
            text: text,
            highContrast: high,
          );
          await tester.pumpWidget(const SizedBox());
          await fresh();
          await openGame(tester, game, store, view: view, tier: tier);
          expect(pieces(), findsWidgets);
          await solve(tester, right: false);
          expect(find.byType(PlayFrame), findsOneWidget);
          expect(tester.takeException(), isNull, reason: '$size x$text');
        }
      }
    });

    testWidgets('$id meets the tap target and label guidelines', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      const view = PlayView(size: Size(320, 640));
      await openGame(tester, game, store, view: view, tier: 2);
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      handle.dispose();
    });
  }
}
