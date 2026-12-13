import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';

/// Optional quiet background loop for Zen. Off by default; it plays only
/// while this switch's screen is open and stops when it closes.
class AmbientMusicSwitch extends StatefulWidget {
  const AmbientMusicSwitch({super.key});

  /// Three CC0 loops; sources in docs/redesign/AUDIO_SOURCES.md.
  static const tracks = [
    'audio/ambient_heavenly_loop.ogg',
    'audio/ambient_relaxing_loop.ogg',
    'audio/ambient_calm_loop.mp3',
  ];

  @override
  State<AmbientMusicSwitch> createState() => _AmbientMusicSwitchState();
}

class _AmbientMusicSwitchState extends State<AmbientMusicSwitch> {
  AudioPlayer? _player;
  var _on = false;
  var _track = 0;

  Future<void> _set(bool on) async {
    setState(() => _on = on);
    try {
      if (on) {
        final player = _player ??= AudioPlayer();
        await player.setReleaseMode(ReleaseMode.loop);
        await player.setVolume(.35);
        await player.play(AssetSource(AmbientMusicSwitch.tracks[_track]));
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SwitchListTile(
          secondary: const Icon(Icons.music_note_outlined),
          title: Text(copy.zenMusic),
          subtitle: Text(copy.zenMusicHelp),
          value: _on,
          onChanged: _set,
        ),
        if (_on)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Wrap(
              spacing: 8,
              children: [
                for (final (i, label) in [
                  copy.zenTrackDreamy,
                  copy.zenTrackWarm,
                  copy.zenTrackSoft,
                ].indexed)
                  ChoiceChip(
                    label: Text(label),
                    selected: _track == i,
                    onSelected: (_) {
                      setState(() => _track = i);
                      _set(true);
                    },
                  ),
              ],
            ),
          ),
      ],
    );
  }
}
