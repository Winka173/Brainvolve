import 'package:flutter/services.dart';

const _audio = MethodChannel('cognivia/audio');

Future<bool> playPlatformClip(String name) async =>
    await _audio.invokeMethod<bool>('play', name) ?? false;

Future<bool> playPlatformClipAt(String name, double rate) async =>
    await _audio.invokeMethod<bool>('playRate', {'name': name, 'rate': rate}) ??
    false;

/// Android action haptics ('confirm' or 'reject'); false elsewhere.
Future<bool> platformHaptic(String kind) async =>
    await _audio.invokeMethod<bool>(
      kind == 'rich' ? 'richHaptic' : 'haptic',
      kind,
    ) ??
    false;

Future<void> stopPlatformCue() => _audio.invokeMethod<void>('stop');
