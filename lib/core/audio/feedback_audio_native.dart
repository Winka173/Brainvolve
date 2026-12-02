import 'package:flutter/services.dart';

const _audio = MethodChannel('cognivia/audio');

Future<bool> playPlatformClip(String name) async =>
    await _audio.invokeMethod<bool>('play', name) ?? false;

Future<void> stopPlatformCue() => _audio.invokeMethod<void>('stop');
