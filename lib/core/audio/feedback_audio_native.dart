import 'package:flutter/services.dart';

import 'feedback_cue.dart';

const _audio = MethodChannel('cognivia/audio');

Future<bool> playPlatformCue(FeedbackCue cue) async =>
    await _audio.invokeMethod<bool>('play', cue.name) ?? false;

Future<void> stopPlatformCue() => _audio.invokeMethod<void>('stop');
