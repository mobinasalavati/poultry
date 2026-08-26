const _latinDigits = '0123456789';
const _persianDigits = '۰۱۲۳۴۵۶۷۸۹';

/// Converts Persian-Indic (۰-۹, U+06F0..U+06F9) and Arabic-Indic
/// (٠-٩, U+0660..U+0669) digits to ASCII. All other characters pass through.
String toLatinDigits(String value) {
  final normalized = value.runes.map((rune) {
    if (rune >= 0x06f0 && rune <= 0x06f9) return rune - 0x06f0 + 0x30;
    if (rune >= 0x0660 && rune <= 0x0669) return rune - 0x0660 + 0x30;
    return rune;
  });
  return String.fromCharCodes(normalized);
}

/// Converts ASCII digits to Persian-Indic digits. All other characters pass
/// through, so separators and units survive.
String toPersianDigits(String value) {
  return value.split('').map((character) {
    final index = _latinDigits.indexOf(character);
    return index < 0 ? character : _persianDigits[index];
  }).join();
}

/// [int.tryParse] that first normalises Persian/Arabic digits.
/// Trims surrounding whitespace. Returns null when the text is not a number.
int? tryParsePersianInt(String value) {
  return int.tryParse(toLatinDigits(value.trim()));
}

/// [double.tryParse] that first normalises Persian/Arabic digits and accepts
/// the Persian decimal separator '٫' (U+066B) as well as '.'.
/// Trims surrounding whitespace. Returns null when the text is not a number.
double? tryParsePersianDouble(String value) {
  final normalized = toLatinDigits(value.trim()).replaceAll('٫', '.');
  return double.tryParse(normalized);
}
