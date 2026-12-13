import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/widgets.dart';

import '../../games/framework/game_definition.dart';

/// Player choice for quiet background music during games. Off by default.
final gameMusicEnabled = ValueNotifier<bool>(false);

/// Each skill family has its own CC0 loop (sources in
/// docs/redesign/AUDIO_SOURCES.md), so a session sounds like its skill.
String musicFor(SkillAxis skill) => switch (skill) {
  SkillAxis.memory || SkillAxis.patterns => 'audio/ambient_heavenly_loop.ogg',
  SkillAxis.logic || SkillAxis.problemSolving => 'audio/ambient_calm_loop.mp3',
  SkillAxis.attention ||
  SkillAxis.speed ||
  SkillAxis.multitasking => 'audio/ambient_relaxing_loop.ogg',
  SkillAxis.math ||
  SkillAxis.spatial ||
  SkillAxis.language => 'audio/ambient_relax_background.ogg',
};

/// Plays the skill's loop under a game screen while the setting is on, and
/// pauses whenever the app leaves the foreground.
class GameMusic extends StatefulWidget {
  const GameMusic({super.key, required this.skill, required this.child});

  final SkillAxis skill;
  final Widget child;

  @override
  State<GameMusic> createState() => _GameMusicState();
}

class _GameMusicState extends State<GameMusic> {
  AudioPlayer? _player;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onHide: () => _player?.pause(),
      onShow: _sync,
    );
    gameMusicEnabled.addListener(_sync);
    _sync();
  }

  Future<void> _sync() async {
    try {
      if (!gameMusicEnabled.value) {
        await _player?.stop();
        return;
      }
      final player = _player ??= AudioPlayer();
      await player.setReleaseMode(ReleaseMode.loop);
      await player.setVolume(.25);
      await player.play(AssetSource(musicFor(widget.skill)));
    } on Object {
      // Music is optional; a missing audio backend never blocks a game.
    }
  }

  @override
  void dispose() {
    gameMusicEnabled.removeListener(_sync);
    _lifecycle.dispose();
    _player?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
