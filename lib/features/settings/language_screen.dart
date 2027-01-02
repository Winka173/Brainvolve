import 'package:flutter/material.dart';

import '../../core/storage/app_settings.dart';
import '../../l10n/generated/app_localizations.dart';
import 'settings_controller.dart';

/// The app language: every language in its own name, with a search field that
/// also knows the English names and plain letters.
class LanguageScreen extends StatefulWidget {
  const LanguageScreen({
    super.key,
    required this.controller,
    required this.deviceLanguage,
  });

  final SettingsController controller;

  /// What "the device's language" means right now.
  final AppLanguage deviceLanguage;

  @override
  State<LanguageScreen> createState() => _LanguageScreenState();
}

/// English names and accent-free spellings, for the search field only.
const _aliases = {
  AppLanguage.vietnamese: 'vietnamese tieng viet',
  AppLanguage.spanish: 'spanish espanol castellano',
  AppLanguage.portugueseBrazil: 'portuguese portugues brazil',
  AppLanguage.french: 'french francais',
  AppLanguage.german: 'german',
  AppLanguage.italian: 'italian',
  AppLanguage.dutch: 'dutch',
  AppLanguage.russian: 'russian russkiy',
  AppLanguage.ukrainian: 'ukrainian ukrainska',
  AppLanguage.polish: 'polish',
  AppLanguage.turkish: 'turkish turkce',
  AppLanguage.indonesian: 'indonesian',
  AppLanguage.malay: 'malay melayu',
  AppLanguage.filipino: 'filipino tagalog',
  AppLanguage.thai: 'thai',
  AppLanguage.japanese: 'japanese nihongo',
  AppLanguage.korean: 'korean hangugeo',
  AppLanguage.chineseTraditional: 'chinese traditional zhongwen 中文',
  AppLanguage.arabic: 'arabic',
  AppLanguage.urdu: 'urdu',
  AppLanguage.hindi: 'hindi',
  AppLanguage.bengali: 'bengali bangla',
};

class _LanguageScreenState extends State<LanguageScreen> {
  final _query = TextEditingController();

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  bool _matches(AppLanguage language, AppLocalizations copy, String search) {
    final name = language.nativeName ?? copy.settingsSystem;
    return search.isEmpty ||
        name.toLowerCase().contains(search) ||
        (_aliases[language] ?? '').contains(search);
  }

  void _choose(AppLanguage language) {
    widget.controller.change(SettingsChange(language: language));
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final search = _query.text.trim().toLowerCase();
    final selected = widget.controller.values.language;
    final languages = [
      for (final language in AppLanguage.values)
        if (_matches(language, copy, search)) language,
    ];
    return Scaffold(
      appBar: AppBar(title: Text(copy.language)),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                  child: TextField(
                    controller: _query,
                    onChanged: (_) => setState(() {}),
                    textInputAction: TextInputAction.search,
                    autocorrect: false,
                    onTapOutside: (_) =>
                        FocusManager.instance.primaryFocus?.unfocus(),
                    decoration: InputDecoration(
                      labelText: copy.settingsLanguageSearch,
                      prefixIcon: const Icon(Icons.search_rounded),
                      suffixIcon: _query.text.isEmpty
                          ? null
                          : IconButton(
                              tooltip: copy.gameSearchClear,
                              onPressed: () => setState(_query.clear),
                              icon: const Icon(Icons.close_rounded),
                            ),
                    ),
                  ),
                ),
                Expanded(
                  child: languages.isEmpty
                      ? Padding(
                          padding: const EdgeInsets.all(24),
                          child: Align(
                            alignment: Alignment.topCenter,
                            child: Semantics(
                              liveRegion: true,
                              child: Text(copy.settingsLanguageEmpty),
                            ),
                          ),
                        )
                      : ListView.builder(
                          keyboardDismissBehavior:
                              ScrollViewKeyboardDismissBehavior.onDrag,
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
                          itemCount: languages.length,
                          itemBuilder: (context, i) {
                            final language = languages[i];
                            final on = language == selected;
                            return Semantics(
                              button: true,
                              selected: on,
                              child: ListTile(
                                minTileHeight: 54,
                                selected: on,
                                selectedTileColor: colors.primaryContainer,
                                selectedColor: colors.onPrimaryContainer,
                                title: Text(
                                  language.nativeName ?? copy.settingsSystem,
                                ),
                                subtitle: language == AppLanguage.system
                                    ? Text(widget.deviceLanguage.nativeName!)
                                    : null,
                                trailing: on
                                    ? const Icon(Icons.check_rounded)
                                    : null,
                                onTap: () => _choose(language),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
