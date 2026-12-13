import 'dart:js_interop';

import 'package:web/web.dart' as web;

final _clips = <String, web.HTMLAudioElement>{};
web.HTMLAudioElement? _active;

Future<bool> playPlatformClip(String name) async {
  final clip = _clips.putIfAbsent(
    name,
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

Future<bool> playPlatformClipAt(String name, double rate) async {
  final played = await playPlatformClip(name);
  _active?.playbackRate = rate;
  return played;
}

Future<bool> platformHaptic(String kind) async => false;

Future<void> stopPlatformCue() async => _stop();
