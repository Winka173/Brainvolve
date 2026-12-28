import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'app/cognivia_app.dart';
import 'core/cloud/cloud_account.dart';
import 'core/cloud/cloud_config.dart';
import 'core/design/kids_mode.dart';
import 'core/audio/game_music.dart';
import 'core/audio/haptics.dart';
import 'core/design/moment_memory.dart';
import 'core/design/motion.dart';
import 'core/design/rive_art.dart';
import 'core/platform/review_prompt.dart';
import 'core/storage/backup_files_native.dart'
    if (dart.library.js_interop) 'core/storage/backup_files_web.dart';
import 'core/storage/memory_sql_store.dart';
import 'features/purchases/premium_access.dart';
import 'features/purchases/store_purchase_gateway.dart';
import 'core/storage/progress_database_native.dart'
    if (dart.library.js_interop) 'core/storage/progress_database_web.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  startRive();
  final store = MemorySqlStore.open(openProgressDatabase);
  if (brainvolveCloudConfigured) {
    CloudAccount.boot(
      backup: store,
      history: store,
      marks: (load: store.loadAppText, save: store.saveAppText),
    ).ignore();
  }
  ReviewPrompt.loadText = store.loadAppText;
  ReviewPrompt.saveText = store.saveAppText;
  MomentMemory.load = store.loadAppText;
  MomentMemory.save = store.saveAppText;
  store.loadAppText('effects_level').then((value) {
    effectsLevel.value = EffectsLevel.values.firstWhere(
      (level) => level.name == value,
      orElse: () => EffectsLevel.full,
    );
    effectsLevel.addListener(
      () => store.saveAppText('effects_level', effectsLevel.value.name),
    );
  });
  store.loadAppFlag('game_music').then((value) {
    gameMusicEnabled.value = value ?? false;
    gameMusicEnabled.addListener(
      () => store.saveAppFlag('game_music', gameMusicEnabled.value),
    );
  });
  store.loadAppFlag('readable_font').then((value) {
    readableFont.value = value ?? false;
    readableFont.addListener(
      () => store.saveAppFlag('readable_font', readableFont.value),
    );
  });
  store.loadAppFlag('kids_mode').then((value) {
    kidsMode.value = value ?? false;
    kidsMode.addListener(() => store.saveAppFlag('kids_mode', kidsMode.value));
  });
  store.loadAppText('kids_sessions').then((value) {
    kidsSessions.value = decodeKidsSessions(value);
    kidsSessions.addListener(
      () => store.saveAppText(
        'kids_sessions',
        encodeKidsSessions(kidsSessions.value),
      ),
    );
  });
  store.loadAppFlag('haptics').then((value) {
    hapticsEnabled.value = value ?? true;
    hapticsEnabled.addListener(
      () => store.saveAppFlag('haptics', hapticsEnabled.value),
    );
  });
  final mobile =
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);
  final premium = PremiumAccess(
    gateway: mobile
        ? StorePurchaseGateway()
        : const UnavailablePurchaseGateway(),
    cache: store,
  )..start();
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
      puzzleLevelStore: store,
      gardenStore: store,
      trainingProgressStore: store,
      dailyTrainingStore: store,
      dailyChallengeStore: store,
      premium: premium,
      loadFavourites: store.loadFavourites,
      saveFavourites: store.saveFavourites,
      loadWelcomeSeen: () => store.loadAppFlag('welcome_seen'),
      saveWelcomeSeen: () => store.saveAppFlag('welcome_seen', true),
      backupStore: store,
      backupFiles: platformBackupFiles(),
    ),
  );
}
