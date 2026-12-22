import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/language/brevity_content.dart';
import 'package:cognivia/games/language/brevity_rules.dart';
import 'package:cognivia/games/language/brevity_screen.dart';
import 'package:cognivia/games/language/brevity_session.dart';
import 'package:cognivia/games/language/word_builder_rules.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'language_seeds.dart';

import 'support/shown.dart';

void main() {
  test('every sentence marks exactly one removable word', () {
    for (final lines in [
      for (final l in BrevityDeck.languages) BrevityDeck.content(l),
    ]) {
      expect(lines.length, greaterThanOrEqualTo(BrevityTier.advanced.rounds));
      expect(lines.toSet(), hasLength(lines.length));
      for (final line in lines) {
        final words = line.split(' ');
        expect(
          words.where((w) => w.startsWith('*')),
          hasLength(1),
          reason: line,
        );
        expect(words.length, inInclusiveRange(4, 12), reason: line);
        expect(line.runes.any((r) => r >= 0x300 && r <= 0x36f), isFalse);
        final item = BrevityItem.parse(line);
        expect(item.words[item.extra], words[item.extra].substring(1));
        expect(item.trimmed.split(' '), hasLength(words.length - 1));
      }
    }
  });

  test('decks draw distinct sentences and score the removable word', () {
    for (final language in BrevityDeck.languages) {
      for (final tier in BrevityTier.values) {
        for (var seed = 1; seed <= seedsFor(language, 500); seed++) {
          final deck = BrevityDeck(seed: seed, tier: tier, language: language);
          expect(deck.items, hasLength(tier.rounds));
          expect(
            deck.items.map((i) => i.trimmed).toSet(),
            hasLength(tier.rounds),
          );
        }
      }
      final deck = BrevityDeck(
        seed: 4,
        tier: BrevityTier.starter,
        language: language,
      );
      final run = BrevityRun(deck);
      for (var i = 0; i < deck.items.length; i++) {
        final extra = run.item.extra;
        final pick = i.isEven ? extra : (extra + 1) % run.item.words.length;
        expect(run.apply(BrevityRun.wordAction(pick)), isTrue);
        expect(run.correct, i.isEven);
        expect(run.canApply(BrevityRun.wordAction(0)), isFalse);
        if (!run.complete) run.apply(BrevityRun.advanceAction);
      }
      expect(run.points, 50);
    }
  });

  test('snapshots restore and history scores', () async {
    final source = MemorySqlStore(NativeDatabase.memory());
    final target = MemorySqlStore(NativeDatabase.memory());
    addTearDown(source.close);
    addTearDown(target.close);
    var active = await source.startBrevity(
      seed: 11,
      tier: BrevityTier.starter,
      language: WordLanguage.vietnamese,
    );
    active = await source.saveBrevity(
      active,
      BrevityRun.wordAction(active.replay().item.extra),
      activeMs: 20,
    );
    final checkpoint = active;
    final backup = ProgressBackup.decode(
      (await source.exportProgress()).encode(),
    );
    expect(backup.version, 18);
    expect(backup.coversAllGames, isTrue);
    await target.restoreProgress(backup, RestoreMode.merge);
    active = (await target.activeBrevity())!;
    expect(active.toRow(), checkpoint.toRow());
    while (active.completedMs == null) {
      final run = active.replay();
      active = await target.saveBrevity(
        active,
        run.reviewing
            ? BrevityRun.advanceAction
            : BrevityRun.wordAction(run.item.extra),
        activeMs: active.activeMs + 5,
      );
    }
    final entries = (await target.completedHistory(
      game: GameDefinition.brevity,
    )).entries;
    expect(entries.single.score, 100);
    final row = BrevitySession(
      id: 'e' * 32,
      seed: 43,
      tier: BrevityTier.starter,
      language: WordLanguage.english,
      actions: 'A',
      activeMs: 37,
    ).toRow();
    for (final patch in [
      {'actions': 'Z'},
      {'actions': '-'},
      {'actions': 'AB'},
      {'language': 'unknown'},
      {'scoreVersion': 0},
      {'revision': 6},
    ]) {
      expect(
        () => BrevitySession.decode({...row, ...patch}),
        throwsFormatException,
        reason: '$patch',
      );
    }
  });

  testWidgets('Vietnamese practice at 200% and 320 px strikes the extra word', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final store = MemorySqlStore(NativeDatabase.memory());
    addTearDown(store.close);
    await tester.binding.setSurfaceSize(const Size(320, 1600));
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
        home: BrevityScreen(initialSeed: 61, store: store),
      ),
    );
    await tester.pumpAndSettle();
    final start = find.text(copy.tutorial);
    await tester.ensureVisible(start);
    await tester.tap(start);
    await tester.pumpAndSettle();
    final item = BrevityItem.parse(brevityVietnamese.first);
    final word = find.bySemanticsLabel(
      copy.brevityWord(item.extra + 1, item.words[item.extra]),
    );
    await tester.ensureVisible(word);
    await tester.tap(word);
    await tester.pumpAndSettle();
    expect(shown(copy.brevityRight), findsWidgets);
    expect(shown(copy.brevityTrimmed(item.trimmed)), findsWidgets);
    expect(tester.takeException(), isNull);
    semantics.dispose();
  });
}
