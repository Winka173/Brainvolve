import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/math/dot_estimate_rules.dart';
import 'package:cognivia/games/math/dot_estimate_screen.dart';
import 'package:cognivia/games/math/make_target_rules.dart';
import 'package:cognivia/games/math/make_target_screen.dart';
import 'package:cognivia/games/math/more_or_less_rules.dart';
import 'package:cognivia/games/math/more_or_less_screen.dart';
import 'package:cognivia/games/framework/choice_run.dart';
import 'package:cognivia/games/math/quick_choice.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Independent evaluator for the calculation text: brackets, then the
/// four operations left to right inside each bracket level.
double _eval(String text) {
  final tokens = RegExp(
    r'\d+|[()+\u2212\u00d7\u00f7]',
  ).allMatches(text).map((m) => m[0]!).toList();
  var i = 0;
  late double Function() expr;
  double atom() {
    final t = tokens[i++];
    if (t == '(') {
      final v = expr();
      i++; // ')'
      return v;
    }
    return double.parse(t);
  }

  double term() {
    var v = atom();
    while (i < tokens.length &&
        (tokens[i] == '\u00d7' || tokens[i] == '\u00f7')) {
      final op = tokens[i++];
      final r = atom();
      v = op == '\u00d7' ? v * r : v / r;
    }
    return v;
  }

  expr = () {
    var v = term();
    while (i < tokens.length && (tokens[i] == '+' || tokens[i] == '\u2212')) {
      final op = tokens[i++];
      final r = term();
      v = op == '+' ? v + r : v - r;
    }
    return v;
  };
  return expr();
}

Future<void> _storage<S>({
  required Future<S> Function(MemorySqlStore) start,
  required Future<S> Function(MemorySqlStore, S, String, int) save,
  required Future<S?> Function(MemorySqlStore) active,
  required QuickChoiceRun Function(S) replay,
  required Map<String, Object?> Function(S) row,
  required int? Function(S) completed,
  required GameDefinition game,
}) async {
  final source = MemorySqlStore(NativeDatabase.memory());
  final target = MemorySqlStore(NativeDatabase.memory());
  addTearDown(source.close);
  addTearDown(target.close);
  var s = await start(source);
  s = await save(source, s, replay(s).puzzle.answerIndex.toRadixString(20), 20);
  final checkpoint = s;
  final backup = ProgressBackup.decode(
    (await source.exportProgress()).encode(),
  );
  expect(backup.version, 18);
  expect(backup.coversAllGames, isTrue);
  await target.restoreProgress(backup, RestoreMode.merge);
  s = (await active(target)) as S;
  expect(row(s), row(checkpoint));
  var ms = 30;
  while (completed(s) == null) {
    final run = replay(s);
    s = await save(
      target,
      s,
      run.reviewing
          ? ChoiceRun.advanceAction
          : run.puzzle.answerIndex.toRadixString(20),
      ms += 3,
    );
  }
  expect((await target.completedHistory(game: game)).entries.single.score, 100);
}

Future<void> _practice(
  WidgetTester tester,
  Widget screen,
  QuickChoiceRun practice,
  String Function(AppLocalizations, int) label,
) async {
  final semantics = tester.ensureSemantics();
  await tester.binding.setSurfaceSize(const Size(320, 1800));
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
      home: screen,
    ),
  );
  await tester.pumpAndSettle();
  final start = find.text(copy.tutorial);
  await tester.ensureVisible(start);
  await tester.tap(start);
  await tester.pumpAndSettle();
  final answer = find.widgetWithText(
    OutlinedButton,
    label(copy, practice.puzzle.answerIndex),
  );
  await tester.ensureVisible(answer);
  await tester.tap(answer);
  await tester.pump(const Duration(seconds: 3));
  await tester.pumpAndSettle();
  expect(find.text(copy.quickChoiceRight), findsOneWidget);
  expect(tester.takeException(), isNull);
  semantics.dispose();
}

void main() {
  test('dot clouds: count in range, answer is the count, options spaced', () {
    for (final tier in DotEstimateTier.values) {
      for (var seed = 1; seed <= 1000; seed++) {
        for (final q in DotEstimateDeck(seed: seed, tier: tier).questions) {
          final cells = q.data.skip(1).toList();
          expect(cells.toSet(), hasLength(cells.length));
          expect(cells.length, inInclusiveRange(tier.least, tier.most));
          expect(q.data.first, tier.showMs);
          expect(int.parse(q.options[q.answerIndex]), cells.length);
          final values = q.options.map(int.parse).toList();
          expect(values, hasLength(4));
          for (var a = 0; a < 4; a++) {
            for (var b = a + 1; b < 4; b++) {
              expect(
                (values[a] - values[b]).abs(),
                greaterThanOrEqualTo((values[a] * .2).ceil()),
              );
            }
          }
        }
      }
    }
  });

  test('more or less: the answer follows independently evaluated sides', () {
    for (final tier in MoreOrLessTier.values) {
      for (var seed = 1; seed <= 1000; seed++) {
        for (final q in MoreOrLessDeck(seed: seed, tier: tier).questions) {
          final a = _eval(q.options[0]), b = _eval(q.options[2]);
          expect(a, q.data[0]);
          expect(b, q.data[1]);
          expect(q.answerIndex, a > b ? 0 : (a == b ? 1 : 2));
        }
      }
    }
  });

  test('make 24: exactly one option makes the target, all use the numbers', () {
    for (final tier in MakeTargetTier.values) {
      for (var seed = 1; seed <= 300; seed++) {
        for (final q in MakeTargetDeck(seed: seed, tier: tier).questions) {
          final nums = q.data.skip(1).take(4).toList()..sort();
          var hits = 0;
          for (final (i, option) in q.options.indexed) {
            final used = RegExp(
              r'\d+',
            ).allMatches(option).map((m) => int.parse(m[0]!)).toList()..sort();
            expect(used, nums);
            final v = _eval(option);
            if ((v - tier.target).abs() < 1e-9) {
              hits++;
              expect(i, q.answerIndex);
            }
          }
          expect(hits, 1, reason: '$tier $seed ${q.options}');
        }
      }
    }
  });

  test('snapshots restore and history scores for all three', () async {
    await _storage(
      start: (s) => s.startDotEstimate(seed: 9, tier: DotEstimateTier.starter),
      save: (s, x, a, ms) => s.saveDotEstimate(x, a, activeMs: ms),
      active: (s) => s.activeDotEstimate(),
      replay: (x) => x.replay(),
      row: (x) => x.toRow(),
      completed: (x) => x.completedMs,
      game: GameDefinition.dotEstimate,
    );
    await _storage(
      start: (s) => s.startMoreOrLess(seed: 9, tier: MoreOrLessTier.starter),
      save: (s, x, a, ms) => s.saveMoreOrLess(x, a, activeMs: ms),
      active: (s) => s.activeMoreOrLess(),
      replay: (x) => x.replay(),
      row: (x) => x.toRow(),
      completed: (x) => x.completedMs,
      game: GameDefinition.moreOrLess,
    );
    await _storage(
      start: (s) => s.startMakeTarget(seed: 9, tier: MakeTargetTier.starter),
      save: (s, x, a, ms) => s.saveMakeTarget(x, a, activeMs: ms),
      active: (s) => s.activeMakeTarget(),
      replay: (x) => x.replay(),
      row: (x) => x.toRow(),
      completed: (x) => x.completedMs,
      game: GameDefinition.makeTarget,
    );
  });

  testWidgets('Dot Estimate practice in Vietnamese at 200%', (tester) async {
    final store = MemorySqlStore(NativeDatabase.memory());
    addTearDown(store.close);
    final run = QuickChoiceRun(DotEstimateDeck.practice().questions);
    await _practice(
      tester,
      DotEstimateScreen(initialSeed: 61, store: store),
      run,
      (copy, i) => run.puzzle.options[i],
    );
  });

  testWidgets('More or Less practice in Vietnamese at 200%', (tester) async {
    final store = MemorySqlStore(NativeDatabase.memory());
    addTearDown(store.close);
    final run = QuickChoiceRun(MoreOrLessDeck.practice().questions);
    await _practice(
      tester,
      MoreOrLessScreen(initialSeed: 61, store: store),
      run,
      (copy, i) =>
          [copy.moreOrLessLeft, copy.moreOrLessEqual, copy.moreOrLessRight][i],
    );
  });

  testWidgets('Make 24 practice in Vietnamese at 200%', (tester) async {
    final store = MemorySqlStore(NativeDatabase.memory());
    addTearDown(store.close);
    final run = QuickChoiceRun(MakeTargetDeck.practice().questions);
    await _practice(
      tester,
      MakeTargetScreen(initialSeed: 61, store: store),
      run,
      (copy, i) => run.puzzle.options[i],
    );
  });
}
