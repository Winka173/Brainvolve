import 'dart:js_interop';

import 'package:web/web.dart' as web;

import 'feedback_cue.dart';

final _clips = <FeedbackCue, web.HTMLAudioElement>{};
web.HTMLAudioElement? _active;

Future<bool> playPlatformCue(FeedbackCue cue) async {
  final name = cue.name;
  final clip = _clips.putIfAbsent(
    cue,
    () => web.HTMLAudioElement()
      ..src = 'assets/assets/audio/$name.wav'
      ..preload = 'auto',
  );
  _stop();
  _active = clip;
  await clip.play().toDart;
  return true;
}

void _stop() {
  final clip = _active;
  _active = null;
  if (clip == null) return;
  clip.pause();
  clip.currentTime = 0;
}

Future<void> stopPlatformCue() async => _stop();
