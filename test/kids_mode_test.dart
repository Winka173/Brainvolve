import 'package:cognivia/core/design/kids_mode.dart';
import 'package:cognivia/core/storage/game_history.dart';
import 'package:cognivia/features/insights/brain_score.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/framework/timed_choice.dart';
import 'package:cognivia/games/framework/timed_choice_board.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

HistoryEntry _entry(String id, int score) => HistoryEntry(
  game: GameDefinition.values.first,
  id: id,
  completedAt: DateTime(2026, 12, 20, 10),
  score: score,
  maximum: 100,
  tier: 'starter',
  timing: HistoryTiming.values.first,
  variant: HistoryVariant.values.first,
  scoreVersion: 1,
);

void main() {
  tearDown(() {
    kidsMode.value = false;
    kidsSessions.value = const {};
  });

  test('kids sessions round-trip, ignore junk and keep the newest', () {
    expect(decodeKidsSessions(encodeKidsSessions({'A:1', 'B:2'})), {
      'A:1',
      'B:2',
    });
    expect(decodeKidsSessions('not json'), isEmpty);
    expect(decodeKidsSessions('[1, "C:3"]'), {'C:3'});
    for (var i = 0; i < kidsSessionLimit + 5; i++) {
      markKidsSession('G', '$i');
    }
    expect(kidsSessions.value.length, kidsSessionLimit);
    expect(isKidsSession('G', '0'), isFalse);
    expect(isKidsSession('G', '${kidsSessionLimit + 4}'), isTrue);
  });

  test('kids-mode sessions do not count towards the brain score', () {
    final now = DateTime(2026, 12, 21);
    final normal = brainScore([_entry('a', 40)], now: now);
    markKidsSession(GameDefinition.values.first.id, 'b');
    final withKids = brainScore([_entry('a', 40), _entry('b', 100)], now: now);
    expect(withKids.value, normal.value);
  });

  testWidgets('kids mode switches the pace picker to untimed and locks it', (
    tester,
  ) async {
    kidsMode.value = true;
    TimedChoiceMode? picked;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: TimedChoicePace(
            mode: TimedChoiceMode.timed,
            locked: false,
            onChanged: (mode) => picked = mode,
          ),
        ),
      ),
    );
    await tester.pump();
    expect(picked, TimedChoiceMode.untimed);
    final chips = tester.widgetList<ChoiceChip>(find.byType(ChoiceChip));
    expect(chips.every((chip) => chip.onSelected == null), isTrue);
  });
}
