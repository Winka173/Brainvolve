import 'package:flutter/widgets.dart';

import 'app/cognivia_app.dart';
import 'core/storage/backup_files_native.dart'
    if (dart.library.js_interop) 'core/storage/backup_files_web.dart';
import 'core/storage/memory_sql_store.dart';
import 'core/storage/progress_database_native.dart'
    if (dart.library.js_interop) 'core/storage/progress_database_web.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final store = MemorySqlStore.open(openProgressDatabase);
  runApp(
    CogniviaApp(
      sessionStore: store,
      logicStore: store,
      colorStore: store,
      additionStore: store,
      additionAssessmentStore: store.additionAssessment,
      rotationStore: store,
      reactionStore: store,
      wordStore: store,
      waterStore: store,
      patternStore: store,
      expansionStore: store,
      dualStore: store,
      settingsStore: store,
      historyStore: store,
      gardenStore: store,
      trainingProgressStore: store,
      dailyTrainingStore: store,
      dailyChallengeStore: store,
      backupStore: store,
      backupFiles: platformBackupFiles(),
    ),
  );
}
