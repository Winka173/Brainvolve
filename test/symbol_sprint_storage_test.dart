import 'package:cognivia/core/storage/game_history.dart';
import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/speed/symbol_sprint_rules.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('v18 restores a timed block partway through', () async {
    final source = MemorySqlStore(NativeDatabase.memory());
    final target = MemorySqlStore(NativeDatabase.memory());
    addTearDown(source.close);
    addTearDown(target.close);
    var session = await source.startSymbolSprint(
      seed: 61,
      tier: SymbolSprintTier.advanced,
      mode: TimedChoiceMode.timed,
    );
    var clock = 0;
    Future<void> send(MemorySqlStore store, String action, int gap) async {
      clock += gap;
      session = await store.saveSymbolSprint(session, action, activeMs: clock);
    }

    String right() =>
        SymbolSprintRun.answerAction(session.replay().problem.answerIndex);

    await send(source, SymbolSprintRun.showAction, 30);
    for (var i = 0; i < 4; i++) {
      await send(source, right(), 400 + 50 * i);
    }
    final archive = ProgressBackup.decode(
      (await source.exportProgress()).encode(),
    );
    await target.restoreProgress(archive, RestoreMode.merge);
    session = (await target.activeSymbolSprint())!;
    expect(archive.version, 18);
    expect(archive.symbolSprintSessions!.single.toRow(), session.toRow());
    expect(session.replay().index, 4);
    expect(session.replay().responses.map((item) => item.responseMs), [
      400,
      450,
      500,
      550,
    ]);
    while (!session.replay().complete) {
      final run = session.replay();
      if (run.reviewing) {
        await send(target, SymbolSprintRun.advanceAction, 20);
      } else if (!run.showing) {
        await send(target, SymbolSprintRun.showAction, 20);
      } else {
        await send(target, right(), 500);
      }
    }
    final history = (await target.completedHistory(
      game: GameDefinition.symbolSprint,
    )).entries.single;
    expect(history.score, 100);
    expect(history.timing, HistoryTiming.timed);
  });
}
