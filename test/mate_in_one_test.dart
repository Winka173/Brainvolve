import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/logic/mate_in_one_rules.dart';
import 'package:cognivia/games/logic/mate_in_one_screen.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Independent oracle with its own move rules, written as coordinate
/// arithmetic instead of the game's direction lists.
bool _attacks(Map<int, Piece> b, int from, int to) {
  final p = b[from]!;
  final fr = from ~/ 8, ff = from % 8, tr = to ~/ 8, tf = to % 8;
  final dr = tr - fr, df = tf - ff;
  if (from == to) return false;
  bool clear() {
    final steps = dr.abs() > df.abs() ? dr.abs() : df.abs();
    for (var i = 1; i < steps; i++) {
      if (b.containsKey((fr + dr.sign * i) * 8 + ff + df.sign * i)) {
        return false;
      }
    }
    return true;
  }

  return switch (p.kind) {
    PieceKind.king => dr.abs() <= 1 && df.abs() <= 1,
    PieceKind.knight => dr.abs() * df.abs() == 2,
    PieceKind.rook => (dr == 0 || df == 0) && clear(),
    PieceKind.bishop => dr.abs() == df.abs() && clear(),
    PieceKind.queen => (dr == 0 || df == 0 || dr.abs() == df.abs()) && clear(),
  };
}

bool _check(Map<int, Piece> b, bool white) {
  final k = b.entries
      .firstWhere(
        (e) => e.value.kind == PieceKind.king && e.value.white == white,
      )
      .key;
  return b.entries.any((e) => e.value.white != white && _attacks(b, e.key, k));
}

List<Map<int, Piece>> _moves(Map<int, Piece> b, bool white) => [
  for (final from in b.keys.where((s) => b[s]!.white == white))
    for (var to = 0; to < 64; to++)
      if ((b[to] == null ||
              (b[to]!.white != white && b[to]!.kind != PieceKind.king)) &&
          _attacks(b, from, to))
        () {
          final next = {...b};
          next[to] = next.remove(from)!;
          return next;
        }(),
].where((next) => !_check(next, white)).toList();

int _mates(Map<int, Piece> b) => _moves(
  b,
  true,
).where((next) => _check(next, false) && _moves(next, false).isEmpty).length;

/// First white moves after which every black reply allows a mate.
int _keys(Map<int, Piece> b) => _moves(b, true).where((next) {
  if (_check(next, false) && _moves(next, false).isEmpty) return false;
  final replies = _moves(next, false);
  return replies.isNotEmpty && replies.every((r) => _mates(r) > 0);
}).length;

void main() {
  test('mate in two: key move, black reply, then mate', () {
    final run = MateInOneRun(
      MateInOneDeck(seed: 3, tier: MateInOneTier.advanced),
    );
    for (var round = 0; round < run.roundCount; round++) {
      expect(run.awaitingKey, isTrue);
      final key = run.answer;
      run.apply(MateInOneRun.squareAction(key.from));
      run.apply(MateInOneRun.squareAction(key.to));
      expect(run.reviewing, isFalse);
      expect(run.reply, isNotNull);
      final mate = run.answer;
      expect(run.position.play(mate).mated(false), isTrue);
      run.apply(MateInOneRun.squareAction(mate.from));
      run.apply(MateInOneRun.squareAction(mate.to));
      expect(run.correct, isTrue);
      if (!run.complete) run.apply(MateInOneRun.advanceAction);
    }
    expect(run.points, 100);

    final wrong = MateInOneRun(
      MateInOneDeck(seed: 3, tier: MateInOneTier.advanced),
    );
    final key = wrong.answer;
    final other = wrong.position.legalMoves(true).firstWhere((m) => m != key);
    wrong.apply(MateInOneRun.squareAction(other.from));
    wrong.apply(MateInOneRun.squareAction(other.to));
    expect(wrong.reviewing, isTrue);
    expect(wrong.correct, isFalse);
    expect(wrong.answer, key);
  });

  test('each position is legal and has exactly one mating move', () {
    for (final tier in MateInOneTier.values) {
      for (var seed = 1; seed <= 40; seed++) {
        for (final p in MateInOneDeck(seed: seed, tier: tier).positions) {
          expect(_check(p.pieces, false), isFalse);
          expect(_check(p.pieces, true), isFalse);
          if (tier.twoMoves) {
            expect(_mates(p.pieces), 0, reason: '$tier $seed');
            expect(_keys(p.pieces), 1, reason: '$tier $seed');
          } else {
            expect(_mates(p.pieces), 1, reason: '$tier $seed');
          }
          expect(
            p.pieces.values.where((x) => x.white).length,
            tier.whiteExtras + 1,
          );
        }
      }
    }
    expect(_mates(MateInOneDeck.practice().positions.single.pieces), 1);
  });

  test('a wrong move is graded and the mate is shown', () {
    final run = MateInOneRun(
      MateInOneDeck(seed: 5, tier: MateInOneTier.starter),
    );
    final answer = run.answer;
    expect(run.apply(MateInOneRun.squareAction(answer.from)), isTrue);
    final wrong = run.targets.firstWhere((t) => t != answer.to);
    expect(run.apply(MateInOneRun.squareAction(wrong)), isTrue);
    expect(run.correct, isFalse);
    run.apply(MateInOneRun.advanceAction);
    final next = run.answer;
    run.apply(MateInOneRun.squareAction(next.from));
    run.apply(MateInOneRun.squareAction(next.to));
    expect(run.correct, isTrue);
  });

  test('snapshots restore and history scores', () async {
    final source = MemorySqlStore(NativeDatabase.memory());
    final target = MemorySqlStore(NativeDatabase.memory());
    addTearDown(source.close);
    addTearDown(target.close);
    var active = await source.startMateInOne(
      seed: 7,
      tier: MateInOneTier.starter,
    );
    active = await source.saveMateInOne(
      active,
      MateInOneRun.squareAction(active.replay().answer.from),
      activeMs: 20,
    );
    final checkpoint = active;
    final backup = ProgressBackup.decode(
      (await source.exportProgress()).encode(),
    );
    expect(backup.version, 18);
    expect(backup.coversAllGames, isTrue);
    await target.restoreProgress(backup, RestoreMode.merge);
    active = (await target.activeMateInOne())!;
    expect(active.toRow(), checkpoint.toRow());
    while (active.completedMs == null) {
      final run = active.replay();
      final action = run.reviewing
          ? MateInOneRun.advanceAction
          : run.selected == run.answer.from
          ? MateInOneRun.squareAction(run.answer.to)
          : MateInOneRun.squareAction(run.answer.from);
      active = await target.saveMateInOne(
        active,
        action,
        activeMs: active.activeMs + 5,
      );
    }
    final entries = (await target.completedHistory(
      game: GameDefinition.mateInOne,
    )).entries;
    expect(entries.single.score, 100);
  });

  testWidgets('Vietnamese practice at 200% and 320 px plays the mate', (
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
        home: MateInOneScreen(initialSeed: 61, store: store),
      ),
    );
    await tester.pumpAndSettle();
    Future<void> tap(Finder f) async {
      await tester.ensureVisible(f.first);
      await tester.tap(f.first);
      await tester.pumpAndSettle();
    }

    await tap(find.text(copy.tutorial));
    final position = MateInOneDeck.practice().positions.single;
    final mate = position.matingMoves().single;
    await tap(
      find.bySemanticsLabel(
        copy.mateInOneSquare(
          squareName(mate.from),
          pieceName(copy, position.pieces[mate.from]!),
        ),
      ),
    );
    await tap(find.bySemanticsLabel(copy.mateInOneEmpty(squareName(mate.to))));
    expect(find.text(copy.mateInOneRight), findsOneWidget);
    expect(tester.takeException(), isNull);
    semantics.dispose();
  });
}
