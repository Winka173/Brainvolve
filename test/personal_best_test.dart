import 'package:cognivia/core/storage/game_history.dart';
import 'package:cognivia/features/modes/personal_best_screen.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/l10n/game_copy.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

HistoryEntry entry(
  GameDefinition game,
  int score, {
  String tier = 'starter',
  HistoryTiming timing = HistoryTiming.selfPaced,
}) => HistoryEntry(
  game: game,
  id: '${game.id}-$score-$tier-${timing.name}',
  completedAt: DateTime(2026, 12, 11),
  score: score,
  maximum: 100,
  tier: tier,
  timing: timing,
  variant: HistoryVariant.regular,
  scoreVersion: 1,
);

Future<void> pump(WidgetTester tester, Widget home) async {
  await tester.binding.setSurfaceSize(const Size(400, 1400));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: home,
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  final copy = lookupAppLocalizations(const Locale('en'));

  testWidgets('a new best only counts against the same conditions', (
    tester,
  ) async {
    final store = _History([entry(GameDefinition.addition, 80)]);
    await pump(
      tester,
      PersonalBestScreen(
        store: store,
        openGame: (game) => const Scaffold(body: Text('game')),
      ),
    );
    final addition = find.text(GameDefinition.addition.title(copy));
    await tester.scrollUntilVisible(addition, 200);
    expect(find.text(copy.bestScore(80, 100)), findsOneWidget);
    Future<void> playAndAdd(HistoryEntry result) async {
      await tester.ensureVisible(addition);
      await tester.tap(addition);
      await tester.pumpAndSettle();
      store.entries.add(result);
      Navigator.of(tester.element(find.text('game'))).pop();
      await tester.pumpAndSettle();
    }

    // A higher score on a harder tier is a different record group, and it
    // is new there, so it counts; a lower score in the same group does not.
    await playAndAdd(entry(GameDefinition.addition, 70));
    expect(
      find.text(copy.bestUnchanged(GameDefinition.addition.title(copy))),
      findsOneWidget,
    );
    await playAndAdd(entry(GameDefinition.addition, 90));
    expect(
      find.text(copy.bestNew(GameDefinition.addition.title(copy), 90, 100)),
      findsOneWidget,
    );
    expect(find.text(copy.bestScore(90, 100)), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Skill Focus keeps the list to the chosen skill', (tester) async {
    await pump(
      tester,
      PersonalBestScreen(
        store: _History([]),
        skillFocus: true,
        openGame: (game) => const SizedBox(),
      ),
    );
    await tester.tap(find.text(SkillAxis.language.label(copy)));
    await tester.pumpAndSettle();
    final free = [
      for (final g in GameDefinition.values)
        if (g.access == GameAccess.free) g,
    ];
    for (final game in free) {
      expect(
        find.text(game.title(copy)),
        game.primary == SkillAxis.language ? findsOneWidget : findsNothing,
      );
    }
    expect(tester.takeException(), isNull);
  });
}

class _History implements GameHistoryStore {
  _History(this.entries);

  final List<HistoryEntry> entries;

  @override
  Future<HistoryPage> completedHistory({
    GameDefinition? game,
    HistoryCursor? after,
    int limit = 20,
  }) async => (
    entries: List<HistoryEntry>.unmodifiable(
      entries.where((e) => game == null || e.game == game),
    ),
    next: null,
  );

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}
