import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_run.dart';
import 'word_language.dart';

export 'word_language.dart';

/// Content language for language choice games (the replayed first action
/// is [WordLanguage.action]).
typedef ContentLanguage = WordLanguage;

/// The content language for an interface [locale]: its own language when
/// [available] has it, otherwise English.
WordLanguage languageForLocale(
  Locale locale, [
  Iterable<WordLanguage>? available,
]) {
  final match = WordLanguage.fromCode(locale.languageCode);
  final options = available ?? WordLanguage.values;
  if (match != null && options.contains(match)) return match;
  return WordLanguage.english;
}

/// A choice deck whose questions depend on the content language picked as
/// the first action, so sessions replay exactly without storing a language
/// column.
class LanguageChoiceRun<Q extends ChoiceQuestion>
    implements RoundRun, MarkedRun {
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
  @override
  List<bool> get marks => _run?.marks ?? const [];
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

  /// Typed answers: the screen compares the typed text and sends only the
  /// verdict, scored like choosing the right or a wrong option.
  static const typedMatchAction = 'T';
  static const typedMissAction = 'X';

  var _typed = 0;
  var _typedCorrect = 0;
  int get typed => _typed;
  int get typedCorrect => _typedCorrect;

  /// Compares typed text with an answer, ignoring case, surrounding spaces
  /// and repeated spaces; Vietnamese tone marks must match.
  static bool typedMatches(String typed, String answer) {
    String clean(String s) =>
        s.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
    return clean(typed).isNotEmpty && clean(typed) == clean(answer);
  }

  @override
  bool canApply(String action) {
    final run = _run;
    if (run == null) {
      return ContentLanguage.values.any((l) => l.action == action);
    }
    if (action == typedMatchAction || action == typedMissAction) {
      return !run.reviewing;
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
    if (action == typedMatchAction || action == typedMissAction) {
      final match = action == typedMatchAction;
      _typed++;
      if (match) _typedCorrect++;
      final answer = run.puzzle.answerIndex;
      return run.apply(answerAction(match ? answer : (answer == 0 ? 1 : 0)));
    }
    return run.apply(action);
  }
}

/// Lets the player choose the content language before the first question,
/// suggesting the interface language first.
class ContentLanguagePicker extends StatelessWidget {
  const ContentLanguagePicker({
    super.key,
    required this.onPick,
    this.languages = const [WordLanguage.english, WordLanguage.vietnamese],
    this.prompt = true,
  });

  final ValueChanged<ContentLanguage> onPick;

  /// Languages that have content for this game.
  final List<WordLanguage> languages;

  /// Whether the question stands above the buttons.
  final bool prompt;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final suggested = languageForLocale(
      Localizations.localeOf(context),
      languages,
    );
    final order = [suggested, ...languages.where((l) => l != suggested)];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (prompt) ...[
          Text(
            copy.languageContentPrompt,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
        ],
        for (final language in order)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: language == suggested
                ? FilledButton(
                    onPressed: () => onPick(language),
                    child: Text(name(copy, language)),
                  )
                : OutlinedButton(
                    onPressed: () => onPick(language),
                    child: Text(name(copy, language)),
                  ),
          ),
        Text(copy.languageContentReview),
      ],
    );
  }

  static String name(AppLocalizations copy, ContentLanguage language) =>
      switch (language) {
        WordLanguage.english => copy.english,
        WordLanguage.vietnamese => copy.vietnamese,
        _ => language.nativeName,
      };
}

/// Lets the player type the answer instead of choosing it. Only the verdict
/// is sent, so typed answers replay exactly.
class TypedAnswerField extends StatefulWidget {
  const TypedAnswerField({
    super.key,
    required this.answer,
    required this.submit,
    this.enabled = true,
  });

  final bool enabled;
  final String answer;
  final ValueChanged<String> submit;

  @override
  State<TypedAnswerField> createState() => _TypedAnswerFieldState();
}

class _TypedAnswerFieldState extends State<TypedAnswerField> {
  final _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _check() {
    if (_text.text.trim().isEmpty) return;
    widget.submit(
      LanguageChoiceRun.typedMatches(_text.text, widget.answer)
          ? LanguageChoiceRun.typedMatchAction
          : LanguageChoiceRun.typedMissAction,
    );
  }

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _text,
              enabled: widget.enabled,
              decoration: InputDecoration(labelText: copy.languageTypeLabel),
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _check(),
            ),
          ),
          const SizedBox(width: 8),
          Tooltip(
            message: copy.languageTypeCheck,
            child: IconButton.filled(
              onPressed: widget.enabled ? _check : null,
              constraints: const BoxConstraints.tightFor(width: 56, height: 56),
              icon: Icon(
                Icons.check_rounded,
                color: Theme.of(context).colorScheme.onPrimary,
                semanticLabel: copy.languageTypeCheck,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
