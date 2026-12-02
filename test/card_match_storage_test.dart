import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/memory/card_match_rules.dart';
import 'package:cognivia/games/memory/card_match_session.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'transfer retains exposed cards and completed scoring is replayed',
    () async {
      final source = MemorySqlStore(NativeDatabase.memory());
      final restored = MemorySqlStore(NativeDatabase.memory());
      addTearDown(source.close);
      addTearDown(restored.close);
      final started = await source.startCardMatch(
        seed: 42,
        tier: CardMatchTier.starter,
      );
      final first = await source.saveCardMatch(started, '0', activeMs: 120);
      final retry = await source.saveCardMatch(started, '0', activeMs: 120);
      expect(retry.toRow(), first.toRow());
      await expectLater(
        source.saveCardMatch(started, '1', activeMs: 120),
        throwsA(isA<CardMatchConflict>()),
      );

      final deck = first.replay().deck.cards;
      final partner = deck.lastIndexOf(deck.first);
      final second = await source.saveCardMatch(
        first,
        partner.toRadixString(20),
        activeMs: 345,
      );
      final archive = ProgressBackup.decode(
        (await source.exportProgress()).encode(),
      );
      expect(archive.version, 18);
      expect(archive.coversAllGames, isTrue);
      await restored.restoreProgress(archive, RestoreMode.merge);
      final olderV18 = ProgressBackup(const [], sequenceSessions: const []);
      expect(olderV18.version, 18);
      await restored.restoreProgress(olderV18, RestoreMode.replace);
      var session = (await restored.activeCardMatch())!;
      expect(session.toRow(), second.toRow());
      final reopened = session.replay();
      expect(reopened.first, 0);
      expect(reopened.second, partner);
      expect(reopened.matchedLast, isTrue);

      for (final symbol in deck.toSet().skip(1)) {
        session = await restored.saveCardMatch(
          session,
          CardMatchRun.advanceAction,
          activeMs: session.activeMs,
        );
        for (final position in [
          deck.indexOf(symbol),
          deck.lastIndexOf(symbol),
        ]) {
          session = await restored.saveCardMatch(
            session,
            position.toRadixString(20),
            activeMs: session.activeMs + 8,
          );
        }
      }
      final result = (await restored.latestCardMatch())!;
      final history = (await restored.completedHistory(
        game: GameDefinition.cardMatch,
      )).entries;
      expect(result.toRow(), session.toRow());
      expect(history.single.score, 100);
      expect(history.single.activeMs, session.activeMs);
      expect(await restored.activeCardMatch(), isNull);
    },
  );

  test('strict row validation rejects corrupt actions and completion', () {
    final row = CardMatchSession(
      id: 'c' * 32,
      seed: 3,
      tier: CardMatchTier.standard,
      actions: '0',
      activeMs: 42,
    ).toRow();
    for (final patch in [
      {'revision': 0},
      {'actions': '00', 'revision': 2},
      {'actions': '0j', 'revision': 2},
      {'completedMs': 1},
      {'activeMs': -1},
    ]) {
      expect(
        () => CardMatchSession.decode({...row, ...patch}),
        throwsFormatException,
      );
    }
  });
}
