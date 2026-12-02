import 'dart:async';

import 'package:flutter/widgets.dart';

import 'feedback_audio_native.dart'
    if (dart.library.js_interop) 'feedback_audio_web.dart';
import 'feedback_cue.dart';

class FeedbackAudio extends InheritedWidget {
  const FeedbackAudio({super.key, required this.enabled, required super.child});

  final bool enabled;

  static void play(BuildContext context, FeedbackCue cue) {
    if (context.dependOnInheritedWidgetOfExactType<FeedbackAudio>()?.enabled ==
        true) {
      unawaited(preview(cue));
    }
  }

  static Future<bool> preview(FeedbackCue cue) async {
    try {
      return await playPlatformCue(cue);
    } on Object {
      return false;
    }
  }

  static Future<void> stop() async {
    try {
      await stopPlatformCue();
    } on Object {
      // Audio availability must not interrupt gameplay.
    }
  }

  @override
  bool updateShouldNotify(FeedbackAudio oldWidget) =>
      enabled != oldWidget.enabled;
}
