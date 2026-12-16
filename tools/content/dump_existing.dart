// Prints the app's current English or Vietnamese text for one content key,
// so content jobs can avoid repeating it.
// Usage: dart run tools/content/dump_existing.dart <en|vi> <key>
import 'dart:io';

import 'package:cognivia/content/content_index.dart';
import 'package:cognivia/games/language/brevity_rules.dart';
import 'package:cognivia/games/language/four_groups_rules.dart';
import 'package:cognivia/games/language/word_builder_rules.dart';
import 'package:cognivia/games/memory/story_recall_rules.dart';

void main(List<String> args) {
  final language = WordLanguage.fromCode(args[0])!;
  final key = args[1];
  final text = switch (key) {
    'words' => WordBoard.commonWords(language).join(' '),
    'groups' => [
      for (final puzzle in FourGroupsDeck.content(language))
        [for (final g in puzzle) '${g.name}: ${g.words.join(', ')}'].join('\n'),
    ].join('\n\n'),
    'brevity' => BrevityDeck.content(language).join('\n'),
    'stories' => [
      for (final s in StoryRecallDeck.stories(language))
        ['# ${s.title}', for (final q in s.questions) '? ${q.prompt}'].join('\n'),
    ].join('\n\n'),
    _ => contentText(language, ContentKey.values.byName(key)) ?? '',
  };
  stdout.write(text);
}
