import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/framework/choice_run.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/math/quick_choice.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'shown.dart';

Future<void> checkQuickStorage<S>({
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

Future<void> checkQuickPractice(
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
  // A button on the older boards, a piece on the play frame.
  final answer = find.text(label(copy, practice.puzzle.answerIndex)).last;
  await tester.ensureVisible(answer);
  await tester.tap(answer);
  await tester.pump(const Duration(seconds: 3));
  await tester.pumpAndSettle();
  // Written on the older boards, announced on the play frame.
  expect(
    find.text(copy.quickChoiceRight).evaluate().isNotEmpty ||
        shown(copy.quickChoiceRight).evaluate().isNotEmpty,
    isTrue,
  );
  expect(tester.takeException(), isNull);
  semantics.dispose();
}
