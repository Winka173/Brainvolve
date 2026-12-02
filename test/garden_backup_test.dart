import 'dart:convert';
import 'dart:typed_data';

import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/features/garden/garden_backup.dart';
import 'package:cognivia/features/garden/garden_layout.dart';
import 'package:crypto/crypto.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const fern = (
    decor: GardenDecor.fern,
    anchor: (row: 0, column: 0),
    turned: false,
  );
  const stones = (
    decor: GardenDecor.stone,
    anchor: (row: 1, column: 1),
    turned: false,
  );

  test(
    'v5 imports layout with undo and preserves edited local layout when merging',
    () async {
      final source = MemorySqlStore(NativeDatabase.memory());
      final target = MemorySqlStore(NativeDatabase.memory());
      addTearDown(source.close);
      addTearDown(target.close);
      final start = await source.openGarden();
      expect((await source.exportProgress()).garden, isNull);
      var edited = await source.saveGarden(start, GardenLayout([fern]));
      edited = await source.saveGarden(edited, GardenLayout([fern, stones]));

      final encoded = (await source.exportProgress()).encode();
      final backup = ProgressBackup.decode(encoded);
      expect(backup.version, ProgressBackup.latestVersion);
      expect(backup.garden?.layout.placements, [fern, stones]);
      expect(backup.garden?.previous?.placements, [fern]);
      await target.restoreProgress(backup, RestoreMode.merge);
      final first = await target.openGarden();
      expect(first.layout.placements, edited.layout.placements);
      await target.restoreProgress(backup, RestoreMode.merge);
      expect((await target.openGarden()).revision, first.revision);
      final local = await target.undoGarden(first);
      expect(local.layout.placements, [fern]);
      await target.restoreProgress(backup, RestoreMode.merge);
      expect((await target.openGarden()).layout.placements, [fern]);

      final old = ProgressBackup(const [], waterSessions: const []);
      await target.restoreProgress(old, RestoreMode.replace);
      expect((await target.openGarden()).layout.placements, [fern]);
      await target.restoreProgress(backup, RestoreMode.replace);
      expect((await target.openGarden()).layout.placements, [fern, stones]);
      expect((await target.openGarden()).previous?.placements, [fern]);
    },
  );

  test(
    'v5 with a fresh checksum still rejects collisions and locked assets',
    () {
      final valid = ProgressBackup(
        const [],
        garden: GardenBackup(skills: 0, layout: GardenLayout([fern])),
      );
      final envelope =
          jsonDecode(utf8.decode(valid.encode())) as Map<String, dynamic>;
      final payload =
          jsonDecode(envelope['payload'] as String) as Map<String, dynamic>;
      final garden = payload['garden'] as Map<String, dynamic>;
      Uint8List reencode() {
        final updated = jsonEncode(payload);
        envelope['payload'] = updated;
        envelope['sha256'] = sha256.convert(utf8.encode(updated)).toString();
        return Uint8List.fromList(utf8.encode(jsonEncode(envelope)));
      }

      garden['layout'] = [
        ['fern', 0, 0, false],
        ['stone', 0, 0, false],
      ];
      expect(() => ProgressBackup.decode(reencode()), throwsFormatException);
      garden['layout'] = [
        ['flowers', 0, 0, false],
      ];
      expect(() => ProgressBackup.decode(reencode()), throwsFormatException);
    },
  );
}
