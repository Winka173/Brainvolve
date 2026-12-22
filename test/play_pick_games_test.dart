import 'package:cognivia/core/storage/memory_sql_store.dart';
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
      await tapText(tester, copy.start);
      final dynamic run = await savedRun(tester);
      final int rounds = run.roundCount;
      final marks = <bool>[];
      for (var round = 0; round < rounds; round++) {
        final dynamic now = await savedRun(tester);
        expect(now.round, round);
        final int answer = now.puzzle.answerIndex;
        final wrong = round == 1;
        final pick = wrong
            ? (answer + 1) % (now.puzzle.optionCount as int)
            : answer;
        await tapPiece(tester, pick);
        marks.add(!wrong);
        final look = tester.widget<PlayPiece>(option(pick)).look;
        if (wrong) {
          expect(look, PieceLook.wrong);
          expect(
            tester.widget<PlayPiece>(option(answer)).look,
            PieceLook.answer,
          );
          final frame = tester.widget<PlayFrame>(find.byType(PlayFrame));
          expect(frame.verdict, isFalse);
          expect(frame.said, isNotEmpty);
          // Waits for the player.
          await settle(tester, 2500);
          expect(((await savedRun(tester)) as dynamic).round, round);
          await tapText(tester, frame.next!.label);
        } else {
          await settle(tester, 1500);
        }
      }
      expect(find.byType(PlayResult), findsOneWidget);
      final dynamic saved = await savedRun(tester, latest: true);
      expect(saved.marks, marks);
      expect(saved.totalCorrect, rounds - 1);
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
        await tapText(tester, view.copy.tutorial);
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
          final dynamic run = await savedRun(tester);
          await tapPiece(
            tester,
            ((run.puzzle.answerIndex as int) + 1) %
                (run.puzzle.optionCount as int),
          );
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
