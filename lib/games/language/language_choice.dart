import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_run.dart';

/// Content language for language games; the code is the replayed action.
enum ContentLanguage {
  english('e'),
  vietnamese('v');

  const ContentLanguage(this.action);
  final String action;

  static ContentLanguage forLocale(Locale locale) =>
      locale.languageCode == 'vi' ? vietnamese : english;
}

/// A choice deck whose questions depend on the content language picked as
/// the first action, so sessions replay exactly without storing a language
/// column.
class LanguageChoiceRun<Q extends ChoiceQuestion> implements RoundRun {
  LanguageChoiceRun(this._build, this._rounds);

  static const advanceAction = ChoiceRun.advanceAction;
  static String answerAction(int index) => index.toRadixString(20);

  final List<Q> Function(ContentLanguage language) _build;
  final int _rounds;
  ContentLanguage? _language;
  ChoiceRun<Q>? _run;

  ContentLanguage? get language => _language;
  ChoiceRun<Q> get choices => _run!;
  Q get puzzle => choices.puzzle;
  int? get selected => _run?.selected;
  int get totalCorrect => _run?.totalCorrect ?? 0;

  @override
  int get round => _run?.round ?? 0;
  @override
  int get roundCount => _run?.roundCount ?? _rounds;
  @override
  int get points => _run?.points ?? 0;
  @override
  bool get reviewing => _run?.reviewing ?? false;
  @override
  bool get correct => _run?.correct ?? false;
  @override
  bool get complete => _run?.complete ?? false;

  @override
  bool canApply(String action) {
    final run = _run;
    if (run == null) {
      return ContentLanguage.values.any((l) => l.action == action);
    }
    return run.canApply(action);
  }

  @override
  bool apply(String action) {
    if (!canApply(action)) return false;
    final run = _run;
    if (run == null) {
      _language = ContentLanguage.values.firstWhere((l) => l.action == action);
      _run = ChoiceRun(_build(_language!));
      return true;
    }
    return run.apply(action);
  }
}

/// Lets the player choose the content language before the first question,
/// suggesting the interface language first.
class ContentLanguagePicker extends StatelessWidget {
  const ContentLanguagePicker({super.key, required this.onPick});

  final ValueChanged<ContentLanguage> onPick;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final suggested = ContentLanguage.forLocale(
      Localizations.localeOf(context),
    );
    final order = [
      suggested,
      ...ContentLanguage.values.where((l) => l != suggested),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          copy.languageContentPrompt,
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        for (final language in order)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: language == suggested
                ? FilledButton(
                    onPressed: () => onPick(language),
                    child: Text(_name(copy, language)),
                  )
                : OutlinedButton(
                    onPressed: () => onPick(language),
                    child: Text(_name(copy, language)),
                  ),
          ),
        Text(copy.languageContentReview),
      ],
    );
  }

  static String _name(AppLocalizations copy, ContentLanguage language) =>
      language == ContentLanguage.english ? copy.english : copy.vietnamese;
}
