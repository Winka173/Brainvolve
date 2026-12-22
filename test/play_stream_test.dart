import 'package:cognivia/games/framework/play/play.dart';
import 'package:cognivia/games/speed/color_rush_rules.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/stage_game.dart';

const _blocks = [
  'SPD03',
  'SPD04',
  'SPD05',
  'SPD06',
  'SPD07',
  'SPD08',
  'SPD09',
  'SPD10',
  'MUL02',
  'MUL06',
  'MUL07',
  'MUL08',
];
const _rounds = ['SPD02', 'SPD11', 'MUL09', 'ATT15'];

void main() {
  stageChecks([..._blocks, ..._rounds]);
  stageTargets([..._blocks, ..._rounds]);

  Finder option(int i) => find
      .descendant(of: find.byType(PlayStream), matching: find.byType(PlayPiece))
      .at(i);

  Future<StageGame> start(WidgetTester tester, {bool timed = true}) async {
    final game = StageGame(tester);
    await game.open('SPD03');
    if (timed) await game.press(find.text(game.copy.historyTimed));
    await game.press(find.text(game.copy.start));
    await game.press(find.text(game.copy.timedChoiceStart));
    return game;
  }

  testWidgets('the next item is whole and answerable in its first frames', (
    tester,
  ) async {
    await start(tester, timed: false);
    final deck = ColorRushDeck(seed: 11, tier: ColorRushTier.starter);
    final block = deck.blocks.first;
    for (var i = 0; i < 5; i++) {
      final stream = tester.widget<PlayStream>(find.byType(PlayStream));
      expect(stream.item, (0, i));
      // Nothing of the item before is left over it, and it is full size.
      expect(stream.cueLabel, isNotNull);
      final scale = tester.widget<Transform>(
        find
            .ancestor(
              of: find.byType(CuePiece),
              matching: find.byType(Transform),
            )
            .first,
      );
      expect(scale.transform.storage[0], greaterThanOrEqualTo(1));
      await tester.tap(option(block[i].answerIndex));
      // Two short frames: one to send the answer, one to draw what follows.
      await tester.pump(const Duration(milliseconds: 8));
      await tester.pump(const Duration(milliseconds: 8));
      await tester.pump(const Duration(milliseconds: 8));
    }
    final track = tester.widget<StreamTrack>(find.byType(StreamTrack));
    expect(track.marks, List.filled(5, true));
    expect(find.byType(StreamVerdict), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.byType(StreamVerdict), findsNothing);
  });

  for (final id in [..._blocks, ..._rounds]) {
    testWidgets('$id shows item and answers together at 200%', (tester) async {
      final game = StageGame(tester);
      await game.open(
        id,
        locale: const Locale('de'),
        size: const Size(320, 640),
        text: 2,
      );
      await game.practise();
      final cue = tester.getRect(find.byType(CuePiece).first);
      final last = tester.getRect(find.byType(PlayPiece).last);
      expect(cue.top, greaterThanOrEqualTo(50));
      expect(last.bottom, lessThanOrEqualTo(582));
    });
  }

  testWidgets('one tap answers one item, and keys still queue', (tester) async {
    final game = await start(tester, timed: false);
    // Two taps in the same frame: the second is not for the next item.
    final at = tester.getCenter(option(0));
    await tester.tapAt(at);
    await tester.tapAt(at);
    await tester.pumpAndSettle();
    var run = (await game.store.activeColorRush())!.replay();
    expect(run.responses.length, 1);
    await tester.sendKeyEvent(LogicalKeyboardKey.digit1);
    await tester.sendKeyEvent(LogicalKeyboardKey.digit2);
    await tester.pumpAndSettle();
    run = (await game.store.activeColorRush())!.replay();
    expect(run.responses.length, 3);
    // A digit without an answer does nothing.
    await tester.sendKeyEvent(LogicalKeyboardKey.digit9);
    await tester.pumpAndSettle();
    run = (await game.store.activeColorRush())!.replay();
    expect(run.responses.length, 3);
  });

  testWidgets('the HUD shows the clock, the place and the score', (
    tester,
  ) async {
    final game = StageGame(tester);
    await game.open('SPD03');
    await game.press(find.text(game.copy.historyTimed));
    await game.press(find.text(game.copy.start));
    await tester.tap(find.text(game.copy.timedChoiceStart));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 20));
    final hud = tester.widget<PlayHud>(find.byType(PlayHud));
    expect(hud.time!.total.inMilliseconds, ColorRushTier.starter.windowMs);
    expect(hud.time!.quick, isTrue);
    expect(hud.figure, '1/12');
    expect(
      find.bySemanticsLabel(game.copy.timedChoicePosition(1, 12)),
      findsOneWidget,
    );
    expect(find.bySemanticsLabel(game.copy.colorInAppScore(0)), findsOneWidget);
    // No seconds: they would change too fast to read.
    expect(find.textContaining('0:0'), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('the deadline sends one expiry, and waits while saving', (
    tester,
  ) async {
    var expired = 0;
    final answers = <int>[];
    Widget stage({required bool saving}) => MaterialApp(
      home: PlayTheme(
        child: Scaffold(
          body: PlayStream(
            item: 1,
            cue: const CuePiece(child: SizedBox()),
            count: 2,
            option: (i) =>
                (look, ink) => const SizedBox(),
            optionLabel: (i) => 'Answer $i',
            busy: saving,
            onAnswer: answers.add,
            left: const Duration(milliseconds: 500),
            onExpire: saving ? null : () => expired++,
          ),
        ),
      ),
    );
    await tester.pumpWidget(stage(saving: false));
    await tester.pump(const Duration(milliseconds: 490));
    expect(expired, 0);
    await tester.tap(find.bySemanticsLabel('Answer 1'));
    expect(answers, [1]);
    await tester.pumpWidget(stage(saving: true));
    await tester.pump(const Duration(milliseconds: 20));
    expect(expired, 0);
    // Too late to answer.
    expect(find.bySemanticsLabel('Answer 1'), findsNothing);
    await tester.pumpWidget(stage(saving: false));
    await tester.pump();
    await tester.pump();
    expect(expired, 1);
  });

  test('a stream result has one mark per item', () {
    expect(
      streamMarks([
        (answer: 1, expected: 1, responseMs: 300),
        (answer: 0, expected: 1, responseMs: 300),
        (answer: null, expected: 1, responseMs: null),
      ]),
      [true, false, false],
    );
  });
}
