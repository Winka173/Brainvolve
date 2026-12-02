import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:cognivia/core/storage/app_settings.dart';
import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/math/quick_addition_rules.dart';
import 'package:cognivia/games/math/quick_addition_session.dart';
import 'package:crypto/crypto.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'an assessment resumes independently and exports its raw observations',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'cognivia-assessment-',
      );
      final file = File('${directory.path}/progress.sqlite');
      var store = MemorySqlStore(NativeDatabase(file));
      final target = MemorySqlStore(NativeDatabase.memory());
      addTearDown(() async {
        await target.close();
        await store.close();
        await file.delete();
        await directory.delete();
      });
      final free = await store.startAddition(
        seed: 9,
        tier: AdditionTier.standard,
      );
      final attempt = await store.additionAssessment.startAddition(
        seed: 15,
        tier: AdditionTier.starter,
      );
      final checkpoint = await store.additionAssessment.saveAddition(
        attempt,
        null,
      );
      expect(
        await store.additionAssessment
            .saveAddition(attempt, null)
            .then((s) => s.revision),
        1,
      );
      await expectLater(
        store.additionAssessment.saveAddition(attempt, 9),
        throwsA(isA<AdditionSessionConflict>()),
      );

      await store.close();
      store = MemorySqlStore(NativeDatabase(file));
      var session = (await store.additionAssessment.activeAddition())!;
      expect(session.id, checkpoint.id);
      expect(session.answers, [null]);
      while (session.completedMs == null) {
        session = await store.additionAssessment.saveAddition(
          session,
          session.replay().question.answer,
        );
      }
      expect(session.replay().correct, 11);
      expect(session.replay().skipped, 1);
      expect((await store.activeAddition())!.id, free.id);
      expect(await store.latestAdditionResult(), isNull);
      expect((await store.completedHistory()).entries, isEmpty);
      expect((await store.loadTrainingProgress()).experience, 0);

      final second = await store.additionAssessment.startAddition(
        seed: 16,
        tier: AdditionTier.starter,
      );
      final archive = ProgressBackup.decode(
        (await store.exportProgress()).encode(),
      );
      expect(archive.version, ProgressBackup.latestVersion);
      expect(archive.completedCount, 0);
      expect(archive.additionAssessments!.length, 2);
      await target.restoreProgress(archive, RestoreMode.merge);
      expect(
        (await target.restoreProgress(archive, RestoreMode.merge)).added,
        0,
      );
      expect(
        (await target.additionAssessment.latestAdditionResult())!.answers,
        session.answers,
      );
      expect((await target.additionAssessment.activeAddition())!.id, second.id);
      expect((await target.loadTrainingProgress()).experience, 0);
      await target.restoreProgress(ProgressBackup([]), RestoreMode.replace);
      expect((await target.additionAssessment.activeAddition())!.id, second.id);
      await target.restoreProgress(
        ProgressBackup([], additionAssessments: []),
        RestoreMode.replace,
      );
      expect(await target.additionAssessment.activeAddition(), isNull);
      expect(await target.additionAssessment.latestAdditionResult(), isNull);
      await target.restoreProgress(archive, RestoreMode.merge);
      await target.resetLocalProgress();
      expect(await target.additionAssessment.activeAddition(), isNull);
      expect(await target.additionAssessment.latestAdditionResult(), isNull);
    },
  );

  test('assessment store rejects a different tier', () async {
    final store = MemorySqlStore(NativeDatabase.memory());
    addTearDown(store.close);
    await expectLater(
      store.additionAssessment.startAddition(
        seed: 4,
        tier: AdditionTier.advanced,
      ),
      throwsArgumentError,
    );
  });

  test('schema v11 keeps current settings and practice checkpoints', () async {
    final directory = await Directory.systemTemp.createTemp('cognivia-v11-');
    final file = File('${directory.path}/progress.sqlite');
    var store = MemorySqlStore(NativeDatabase(file));
    addTearDown(() async {
      await store.close();
      await file.delete();
      await directory.delete();
    });
    final initial = await store.startAddition(
      seed: 72,
      tier: AdditionTier.standard,
    );
    await store.updateSettings(
      const SettingsChange(
        language: AppLanguage.vietnamese,
        trainingGoal: TrainingGoal.logic,
      ),
    );
    await store.close();
    store = MemorySqlStore(
      NativeDatabase(
        file,
        setup: (database) {
          database.execute('DROP TABLE addition_assessment_v1_sessions');
          database.execute('ALTER TABLE memory_sessions DROP COLUMN active_ms');
          database.execute('PRAGMA user_version = 11');
        },
      ),
    );
    expect((await store.activeAddition())!.id, initial.id);
    final settings = await store.readSettings();
    expect(settings.language, AppLanguage.vietnamese);
    expect(settings.trainingGoal, TrainingGoal.logic);
    expect(await store.additionAssessment.activeAddition(), isNull);
    expect((await store.exportProgress()).additionAssessments, isNull);
  });

  test(
    'a checksummed v7 archive rejects unknown assessment versions and wrong tiers',
    () {
      final session = AdditionSession(
        id: 'a' * 32,
        seed: 9,
        tier: AdditionTier.starter,
        answers: const [],
      );
      final original = ProgressBackup([], additionAssessments: [session]);
      final envelope =
          jsonDecode(utf8.decode(original.encode())) as Map<String, dynamic>;
      final scope =
          jsonDecode(envelope['payload'] as String) as Map<String, dynamic>;
      Uint8List changed(Map<String, dynamic> assessment) {
        final payload = jsonEncode({...scope, 'assessment': assessment});
        return Uint8List.fromList(
          utf8.encode(
            jsonEncode({
              ...envelope,
              'payload': payload,
              'sha256': sha256.convert(utf8.encode(payload)).toString(),
            }),
          ),
        );
      }

      expect(
        () => ProgressBackup.decode(
          changed({
            'version': 2,
            'sessions': [session.toRow()],
          }),
        ),
        throwsFormatException,
      );
      expect(
        () => ProgressBackup.decode(
          changed({
            'version': 1,
            'sessions': [
              {...session.toRow(), 'tier': 'advanced'},
            ],
          }),
        ),
        throwsFormatException,
      );
      expect(
        () => ProgressBackup.decode(
          changed({
            'version': 1,
            'sessions': [
              session.toRow(),
              {...session.toRow(), 'id': 'b' * 32},
            ],
          }),
        ),
        throwsFormatException,
      );
    },
  );
}
