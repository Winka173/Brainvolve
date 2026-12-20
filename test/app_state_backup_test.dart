import 'package:cognivia/core/storage/app_state_backup.dart';
import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('level progress, favourites and comfort settings survive a backup; '
      'premium and sync bookkeeping stay on the device', () async {
    final phone = MemorySqlStore(NativeDatabase.memory());
    addTearDown(phone.close);
    await phone.completePuzzleLevel('PRB16', 1);
    await phone.completePuzzleLevel('PRB16', 2);
    await phone.saveFavourites({'PRB16', 'LOG21'});
    await phone.saveAppFlag('haptics', false);
    await phone.saveAppText('cloud_revision.u1', '7');
    await phone.saveAppText('scores_watermark', '2026-12-01');

    final bytes = (await phone.exportProgress()).encode();
    final backup = ProgressBackup.decode(bytes);
    expect(backup.version, ProgressBackup.appStateVersion);
    expect(backup.appState!.entries.keys, isNot(contains('premium')));
    expect(
      backup.appState!.entries.keys.where((k) => k.contains('cloud_revision')),
      isEmpty,
    );

    final tablet = MemorySqlStore(NativeDatabase.memory());
    addTearDown(tablet.close);
    await tablet.completePuzzleLevel('PRB16', 5);
    await tablet.saveFavourites({'MAT01'});
    await tablet.saveAppFlag('haptics', true);
    await tablet.restoreProgress(backup, RestoreMode.merge);
    // Merge unions levels and favourites, keeps the device's own settings.
    expect(await tablet.loadPuzzleLevels('PRB16'), {1, 2, 5});
    expect(await tablet.loadFavourites(), {'PRB16', 'LOG21', 'MAT01'});
    expect(await tablet.loadAppFlag('haptics'), isTrue);
    expect(await tablet.loadAppText('scores_watermark'), isNull);

    final fresh = MemorySqlStore(NativeDatabase.memory());
    addTearDown(fresh.close);
    await fresh.completePuzzleLevel('PRB16', 9);
    await fresh.restoreProgress(backup, RestoreMode.replace);
    expect(await fresh.loadPuzzleLevels('PRB16'), {1, 2});
    expect(await fresh.loadAppFlag('haptics'), isFalse);
  });

  test('decoding rejects device-only or malformed rows', () {
    expect(
      () => AppStateBackup.decode({
        'version': 1,
        'entries': {'premium': '"yes"'},
      }),
      throwsFormatException,
    );
    expect(
      () => AppStateBackup.decode({
        'version': 1,
        'entries': {'favourites': 'not json'},
      }),
      throwsFormatException,
    );
    expect(
      AppStateBackup.merge('favourites', '["a"]', '["b","a"]'),
      '["a","b"]',
    );
    expect(
      AppStateBackup.merge('text.effects_level', '"light"', '"full"'),
      '"light"',
    );
  });

  test('a multi-file backup set carries the app state too', () async {
    final store = MemorySqlStore(NativeDatabase.memory());
    addTearDown(store.close);
    await store.completePuzzleLevel('LOG21', 3);
    final files = ProgressBackupSet.encode(await store.exportProgress());
    final back = ProgressBackupSet.decode(files);
    expect(back.appState!.entries['text.levels.LOG21'], isNotNull);
  });
}
