import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';

/// Optional quiet background loop for Zen. Off by default; it plays only
/// while this switch's screen is open and stops when it closes.
class AmbientMusicSwitch extends StatefulWidget {
  const AmbientMusicSwitch({super.key});

  static const asset = 'audio/ambient_heavenly_loop.ogg';

  @override
  State<AmbientMusicSwitch> createState() => _AmbientMusicSwitchState();
}

class _AmbientMusicSwitchState extends State<AmbientMusicSwitch> {
  AudioPlayer? _player;
  var _on = false;

  Future<void> _set(bool on) async {
    setState(() => _on = on);
    try {
      if (on) {
        final player = _player ??= AudioPlayer();
        await player.setReleaseMode(ReleaseMode.loop);
        await player.setVolume(.35);
        await player.play(AssetSource(AmbientMusicSwitch.asset));
      } else {
        await _player?.stop();
      }
    } on Object {
      if (mounted) setState(() => _on = false);
    }
  }

  @override
  void dispose() {
    _player?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return SwitchListTile(
      secondary: const Icon(Icons.music_note_outlined),
      title: Text(copy.zenMusic),
      subtitle: Text(copy.zenMusicHelp),
      value: _on,
      onChanged: _set,
    );
  }
}
