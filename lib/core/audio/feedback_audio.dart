import 'dart:async';

import 'package:flutter/widgets.dart';

import 'feedback_audio_native.dart'
    if (dart.library.js_interop) 'feedback_audio_web.dart';
import '../../games/framework/game_definition.dart';
import 'feedback_cue.dart';

class FeedbackAudio extends InheritedWidget {
  const FeedbackAudio({super.key, required this.enabled, required super.child});

  final bool enabled;

  static void play(BuildContext context, FeedbackCue cue) {
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    if ((lifecycle == null || lifecycle == AppLifecycleState.resumed) &&
        context.getInheritedWidgetOfExactType<FeedbackAudio>()?.enabled ==
            true) {
      unawaited(preview(cue));
    }
  }

  static void outcome(BuildContext context, {required bool correct}) =>
      play(context, correct ? FeedbackCue.correct : FeedbackCue.review);

  static void silenceEnabledGame(BuildContext context) {
    if (context.getInheritedWidgetOfExactType<FeedbackAudio>()?.enabled ==
        true) {
      unawaited(stop());
    }
  }

  /// A right answer plays its skill's sound, a miss the shared one, when
  /// the player has sound effects on.
  static void answer(
    BuildContext context,
    SkillAxis skill, {
    required bool correct,
  }) {
    final audio = context.getInheritedWidgetOfExactType<FeedbackAudio>();
    if (audio == null || !audio.enabled) return;
    _play(
      correct
          ? 'skill_${skill == SkillAxis.problemSolving ? 'problem_solving' : skill.name}'
          : 'miss',
    );
  }

  static final _memoryClip = RegExp(r'^memory_(?:soft|bell|reed)_[1-5]$');

  static Future<bool> preview(FeedbackCue cue) => _play(cue.name);

  /// Playback initiated by an explicit choice to use the audible game mode.
  static Future<bool> playMemoryTone(String name) async =>
      _memoryClip.hasMatch(name) && await _play(name);

  static Future<bool> _play(String name) async {
    try {
      return await playPlatformClip(name);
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
