import 'package:cognivia/core/storage/game_history.dart';
import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/attention/symbol_scanner_rules.dart';
import 'package:cognivia/games/attention/symbol_scanner_session.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'v18 restores reported timing, seals a late mark and separates history',
    () async {
      final source = MemorySqlStore(NativeDatabase.memory());
      addTearDown(source.close);
      var timed = await source.startSymbolScanner(
        seed: 61,
        tier: SymbolScannerTier.starter,
        mode: SymbolScannerMode.timed,
      );
      timed = await source.saveSymbolScanner(
        timed,
        SymbolScannerRun.beginAction,
        activeMs: 100,
      );
      timed = await source.saveSymbolScanner(timed, '0', activeMs: 1000);
      timed = await source.saveSymbolScannerTime(timed, 6100);
      final backup = ProgressBackup.decode(
        (await source.exportProgress()).encode(),
      );
      final target = MemorySqlStore(NativeDatabase.memory());
      addTearDown(target.close);
      await target.restoreProgress(backup, RestoreMode.merge);
      var recovered = (await target.activeSymbolScanner())!;
      expect(backup.version, 18);
      expect(backup.symbolScannerSessions!.single.toRow(), recovered.toRow());
      expect(recovered.replay().remainingMs, 1500);
      expect(recovered.replay().picked, {0});
      recovered = await target.saveSymbolScanner(
        recovered,
        '1',
        activeMs: 7600,
      );
      expect(recovered.actions.last, (
        input: SymbolScannerRun.nextLineAction,
        activeMs: 7600,
      ));
      expect(recovered.replay().panelReview.first.picked, {0});
      expect(recovered.replay().currentLine, 1);
      expect(
        () => SymbolScannerSession.decode({
          ...recovered.toRow(),
          'actions': [
            ['~', 100],
            ['0', 1000],
            ['1', 7600],
          ],
        }),
        throwsFormatException,
      );
      final completed = await _finish(target, recovered);
      final another = await _finish(
        target,
        await target.startSymbolScanner(
          seed: 61,
          tier: SymbolScannerTier.starter,
          mode: SymbolScannerMode.selfPaced,
        ),
      );
      final results = (await target.completedHistory(
        game: GameDefinition.symbolScanner,
      )).entries;
      expect(
        results.singleWhere((entry) => entry.id == completed.id).timing,
        HistoryTiming.timed,
      );
      final selfPaced = results.singleWhere((entry) => entry.id == another.id);
      expect(selfPaced.timing, HistoryTiming.selfPaced);
      expect(selfPaced.score, 100);
    },
  );
}

Future<SymbolScannerSession> _finish(
  MemorySqlStore store,
  SymbolScannerSession session,
) async {
  while (session.completedMs == null) {
    final run = session.replay();
    final remaining = run.line.matches.difference(run.picked);
    final action = run.reviewing
        ? SymbolScannerRun.advanceAction
        : !run.started
        ? SymbolScannerRun.beginAction
        : remaining.isNotEmpty
        ? SymbolScannerRun.mark(remaining.first)
        : SymbolScannerRun.nextLineAction;
    session = await store.saveSymbolScanner(
      session,
      action,
      activeMs: session.activeMs + 10,
    );
  }
  return session;
}
