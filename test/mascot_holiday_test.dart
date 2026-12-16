import 'package:cognivia/core/design/mascot.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('holiday greetings fall on their days only', () {
    final copy = lookupAppLocalizations(const Locale('vi'));
    expect(mascotHoliday(copy, DateTime(2027, 1, 1)), copy.mascotNewYear);
    expect(mascotHoliday(copy, DateTime(2026, 12, 25)), copy.mascotChristmas);
    expect(mascotHoliday(copy, DateTime(2027, 2, 7)), copy.mascotLunarNewYear);
    expect(mascotHoliday(copy, DateTime(2026, 9, 25)), copy.mascotMidAutumn);
    expect(mascotHoliday(copy, DateTime(2026, 12, 16)), isNull);
  });
}
