import 'dart:convert';
import 'dart:typed_data';

import 'package:cognivia/core/cloud/cloud_account.dart';
import 'package:cognivia/core/cloud/cloud_sync.dart';
import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/features/training/daily_training.dart';
import 'package:cognivia/games/attention/color_conflict_rules.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/patterns/sequence_evolution_rules.dart';
import 'package:crypto/crypto.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/random_play.dart';

MemorySqlStore _open() {
  final store = MemorySqlStore(NativeDatabase.memory());
  addTearDown(store.close);
  return store;
}

/// The backup file with [edit] applied to its payload and a matching checksum.
List<int> _edited(List<int> file, void Function(Map<String, dynamic>) edit) {
  final envelope = jsonDecode(utf8.decode(file)) as Map<String, dynamic>;
  final body =
      jsonDecode(envelope['payload'] as String) as Map<String, dynamic>;
  edit(body);
  final payload = jsonEncode(body);
  return utf8.encode(
    jsonEncode({
      ...envelope,
      'payload': payload,
      'sha256': sha256.convert(utf8.encode(payload)).toString(),
    }),
  );
}

/// BRAIN38-01: one backup with a saved session of every game, written by the
/// real screens, has to come back through the cloud and through a file.
void main() {
  testWidgets(
    'a session of every game survives both kinds of backup',
    (tester) async {
      final phone = _open();
      final today = DateTime.now();
      final plan = await phone.loadDailyTraining(today);
      for (final (i, game) in GameDefinition.values.indexed) {
        await playAtRandom(tester, game, phone, seed: 1000 + i * 7919);
      }
      await tester.pumpWidget(const SizedBox());
      // One finished exercise of the daily plan, as after a normal morning.
      final daily = plan.activities.firstWhere(
        (activity) => activity.state == DailyActivityState.ready,
      );
      expect(daily.day, DailyTrainingPlan.calendarDay(today));
      var color = await phone.activeColor();
      while (color != null && color.completedMs == null) {
        color = await phone.saveColor(
          color,
          ColorInk.values.first,
          elapsed: color.timed ? const Duration(milliseconds: 400) : null,
          timingEligible: false,
          activeMs: (color.activeMs ?? 0) + 900,
        );
      }
      await phone.openGarden();
      await phone.saveAppFlag('game_music', true);
      await phone.saveAppText('effects_level', 'full');

      final file = (await phone.exportProgress()).encode();
      final rows =
          (jsonDecode(
                    (jsonDecode(utf8.decode(file)) as Map)['payload'] as String,
                  )
                  as Map)['sessions']
              as List;
      expect(
        {for (final row in rows) (row as Map)['game']},
        {for (final game in GameDefinition.values) game.id},
      );

      // The file.
      final fromFile = _open();
      final backup = ProgressBackup.decode(file, lenient: true);
      expect(backup.unreadable, 0);
      await fromFile.restoreProgress(backup, RestoreMode.merge);
      expect((await fromFile.exportProgress()).encode(), file);

      // The cloud, on a device that has already made today's plan.
      Object? payload;
      Future<Object?> rpc(String fn, Map<String, Object?>? params) async {
        if (fn == 'brainvolve_sync_push') {
          payload = jsonDecode(jsonEncode(params!['payload']));
          return 1;
        }
        return {'revision': 1, 'payload': payload};
      }

      // Outside the test's own clock: the Supabase client keeps timers.
      Future<CloudSync> sync(MemorySqlStore store) async {
        final account = await tester.runAsync(
          () => CloudAccount.signedInForTest(rpc: rpc, backup: store),
        );
        return account!.sync!;
      }

      final here = await sync(phone);
      expect(await tester.runAsync(here.push), isA<CloudSyncPushed>());
      final tablet = _open();
      await tablet.loadDailyTraining(today);
      await tablet.openGarden();
      final there = await sync(tablet);
      final outcome = await tester.runAsync(there.restore);
      expect(outcome, isA<CloudSyncRestored>());
      expect((outcome as CloudSyncRestored).unreadable, 0);
      expect(outcome.report.added, rows.length);
    },
    timeout: const Timeout(Duration(minutes: 5)),
  );

  group('an entry that cannot be read', () {
    late MemorySqlStore phone;
    late List<int> file;
    setUp(() async {
      phone = _open();
      await phone.loadDailyTraining(DateTime(2026, 12, 23));
      await phone.startColor(
        seed: 5,
        tier: ColorConflictTier.starter,
        timed: false,
        shapeCue: true,
        measureActiveTime: true,
      );
      await phone.startSequenceEvolution(
        seed: 5,
        tier: SequenceEvolutionTier.starter,
      );
      file = (await phone.exportProgress()).encode();
    });

    final damage = <String, void Function(Map<String, dynamic>)>{
      'a session of another version': (body) =>
          ((body['sessions'] as List).first as Map)['scoreVersion'] = 99,
      'a session nested too deeply': (body) =>
          ((body['sessions'] as List).first as Map)['actions'] = [
            [
              [1],
            ],
          ],
      'a broken daily plan': (body) =>
          ((body['progression'] as Map)['activities'] as List).removeLast(),
    };
    for (final MapEntry(key: name, value: edit) in damage.entries) {
      test('$name does not block the rest', () async {
        final bad = _edited(file, edit);
        expect(
          () => ProgressBackup.decode(Uint8List.fromList(bad)),
          throwsFormatException,
        );
        final backup = ProgressBackup.decode(
          Uint8List.fromList(bad),
          lenient: true,
        );
        expect(backup.unreadable, 1);
        final tablet = _open();
        final report = await tablet.restoreProgress(backup, RestoreMode.merge);
        expect(report.added, name.contains('session') ? 1 : 2);
      });
    }

    test('a wrong checksum is still refused', () {
      final text = utf8.decode(file).replaceFirst('starter', 'advance');
      expect(
        () => ProgressBackup.decode(utf8.encode(text), lenient: true),
        throwsFormatException,
      );
    });

    test('a file with nothing readable is refused', () {
      final bad = _edited(file, (body) {
        for (final row in body['sessions'] as List) {
          (row as Map)['scoreVersion'] = 99;
        }
        body
          ..remove('progression')
          ..remove('garden');
      });
      expect(
        () => ProgressBackup.decode(Uint8List.fromList(bad), lenient: true),
        throwsFormatException,
      );
    });
  });
}
