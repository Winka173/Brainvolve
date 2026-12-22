import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// App Review refuses text that calls something unreviewed, unfinished or
/// planned. Such facts belong in docs/, never in what players read.
const _everywhere = r'\bbeta\b|coming soon|native[- ]speaker|early access';
const _patterns = {
  'en':
      r'not (yet )?reviewed|awaiting|later version|future (version|update)|'
      r'not (yet )?released|in this build|closed test|not available yet',
  'ar': r'الناطق|قريبًا',
  'bn': r'মাতৃভাষী|শীঘ্রই আস|বিটা',
  'de': r'muttersprach|demnächst',
  'es': r'hablantes nativ|próximamente',
  'fil': r'katutubong|malapit nang duma',
  'fr': r'locuteurs? nati|bientôt disponible|bêta',
  'hi': r'मातृभाषी|जल्द आ|बीटा',
  'id': r'penutur asli|segera hadir',
  'it': r'madrelingua|prossimamente',
  'ja': r'ネイティブ|ベータ|近日',
  'ko': r'원어민|베타|출시 예정',
  'ms': r'penutur asli|akan datang',
  'nl': r'moedertaal|binnenkort',
  'pl': r'ojczyst|wkrótce',
  'pt': r'falantes nativ|em breve',
  'pt_BR': r'falantes nativ|em breve',
  'ru': r'носителями языка|носителем языка|скоро появ|\bбета',
  'th': r'เจ้าของภาษา|เร็วๆ นี้|เบต้า',
  'tr': r'anadil|yakında gel',
  'uk': r'носіями мови|носієм мови|незабаром|\bбета',
  'ur': r'اہلِ? زبان|جلد آ',
  'vi': r'người bản ngữ|chờ .*duyệt|sắp (có|ra mắt)|phiên bản sau|thử nghiệm',
  'zh': r'母语|即将推出|测试版|尚未审',
  'zh_Hant': r'母語|即將推出|測試版|尚未審|尚待',
};

void main() {
  final files = {
    for (final file in Directory('lib/l10n').listSync().whereType<File>())
      if (file.path.endsWith('.arb'))
        file.uri.pathSegments.last
                .replaceFirst('app_', '')
                .replaceFirst('.arb', ''):
            file,
  };

  test('every language is checked', () {
    expect(_patterns.keys.toSet(), files.keys.toSet());
  });

  for (final MapEntry(key: language, value: file) in files.entries) {
    test('$language never tells players that something is unfinished', () {
      final words = RegExp(
        '$_everywhere|${_patterns[language]}',
        caseSensitive: false,
        unicode: true,
      );
      final texts = jsonDecode(file.readAsStringSync()) as Map<String, Object?>;
      expect({
        for (final MapEntry(:key, :value) in texts.entries)
          if (!key.startsWith('@') && value is String && words.hasMatch(value))
            key: value,
      }, isEmpty);
    });
  }
}
