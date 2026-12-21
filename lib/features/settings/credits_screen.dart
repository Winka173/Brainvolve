import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';

typedef _Credit = ({String what, String author, String licence, String source});

/// Third-party work in the app and its licences. CC BY works are listed with
/// title, author, licence and source as their licence requires.
class CreditsScreen extends StatelessWidget {
  const CreditsScreen({super.key});

  static const _animations = <_Credit>[
    (
      what: 'Gummo: interactive blob mascot with 10 moods (plays Dot)',
      author: 'charmotion',
      licence: 'CC BY 4.0, unmodified',
      source: 'rive.app/marketplace/29301-55491',
    ),
    (
      what: 'Fire (streak flame)',
      author: 'margaritas',
      licence: 'CC BY 4.0, unmodified',
      source: 'rive.app/marketplace/16671-31362',
    ),
    (
      what: 'Confetti Animation (perfect score)',
      author: 'sergeyz-GVQH4',
      licence: 'CC BY 4.0, unmodified',
      source: 'rive.app/marketplace/15318-28910',
    ),
  ];

  static const _sounds = <_Credit>[
    (
      what: 'Interface Sounds 1.0 (answer sounds)',
      author: 'Kenney (kenney.nl)',
      licence: 'CC0 1.0',
      source: 'kenney.nl/assets/interface-sounds',
    ),
    (
      what: 'Heavenly Loop, Ambient Relaxing Loop',
      author: 'isaiah658',
      licence: 'CC0 1.0',
      source: 'opengameart.org',
    ),
    (
      what: 'Calm Loop',
      author: 'wipics',
      licence: 'CC0 1.0',
      source: 'opengameart.org/content/calm-loop',
    ),
    (
      what: 'relax_background1',
      author: 'joaquinton',
      licence: 'CC0 1.0',
      source: 'opengameart.org/content/relaxbackground1',
    ),
  ];

  static const _words = <_Credit>[
    (
      what: 'FrequencyWords word lists (OpenSubtitles 2018), filtered',
      author: 'Hermit Dave',
      licence: 'CC BY-SA 4.0',
      source: 'github.com/hermitdave/FrequencyWords',
    ),
    (
      what: 'JMdict common kana readings (via jmdict-simplified)',
      author: 'Electronic Dictionary Research and Development Group',
      licence: 'CC BY-SA 4.0',
      source: 'edrdg.org/jmdict/j_jmdict.html',
    ),
  ];

  static const _fonts = <_Credit>[
    (
      what: 'Nunito',
      author: 'The Nunito Project Authors',
      licence: 'SIL Open Font License 1.1',
      source: 'github.com/google/fonts',
    ),
    (
      what: 'Baloo 2',
      author: 'The Baloo 2 Project Authors',
      licence: 'SIL Open Font License 1.1',
      source: 'github.com/google/fonts',
    ),
    (
      what: 'Be Vietnam Pro',
      author: 'The Be Vietnam Pro Project Authors',
      licence: 'SIL Open Font License 1.1',
      source: 'github.com/google/fonts',
    ),
    (
      what: 'Lexend',
      author: 'The Lexend Project Authors',
      licence: 'SIL Open Font License 1.1',
      source: 'github.com/google/fonts',
    ),
    (
      what:
          'Noto Sans Thai, Arabic, Devanagari, Bengali, JP, KR and TC (subsets)',
      author: 'The Noto Project Authors',
      licence: 'SIL Open Font License 1.1',
      source: 'github.com/google/fonts',
    ),
    (
      what: 'Noto Sans Math (maths symbols subset)',
      author: 'Google',
      licence: 'SIL Open Font License 1.1',
      source: 'github.com/google/fonts',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final theme = Theme.of(context);
    Widget section(String title, List<_Credit> items) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 18),
        Semantics(
          header: true,
          child: Text(title, style: theme.textTheme.titleLarge),
        ),
        for (final c in items)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: SelectableText(
              '${c.what}\n${c.author} · ${c.licence}\n${c.source}',
            ),
          ),
      ],
    );
    return Scaffold(
      appBar: AppBar(title: Text(copy.settingsCredits)),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
              children: [
                Text(copy.creditsIntro),
                section(copy.creditsAnimations, _animations),
                section(copy.creditsSounds, _sounds),
                section(copy.creditsFonts, _fonts),
                section(copy.creditsWords, _words),
                const SizedBox(height: 18),
                Semantics(
                  header: true,
                  child: Text(
                    copy.creditsArt,
                    style: theme.textTheme.titleLarge,
                  ),
                ),
                const SizedBox(height: 10),
                Text(copy.creditsArtBody),
                const SizedBox(height: 18),
                const SelectableText(
                  'CC BY 4.0: creativecommons.org/licenses/by/4.0\n'
                  'CC0 1.0: creativecommons.org/publicdomain/zero/1.0\n'
                  'OFL 1.1: openfontlicense.org',
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
