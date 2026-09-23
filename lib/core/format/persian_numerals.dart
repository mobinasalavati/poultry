const _latinDigits = '0123456789';
const _persianDigits = '۰۱۲۳۴۵۶۷۸۹';

/// Thousands separator used with Persian-Indic digits. Previously U+066C
/// (the Arabic thousands separator, '٬'), which renders as a nearly
/// invisible mark in some fonts/devices — farmers reported grouping looking
/// like it wasn't applied at all. A plain ASCII ',' is unambiguous in every
/// font while the digits themselves stay Persian.
const persianThousandsSeparator = ',';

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

/// [int.tryParse] that first normalises Persian/Arabic digits and strips
/// [persianThousandsSeparator]. Trims surrounding whitespace. Returns null
/// when the text is not a number.
int? tryParsePersianInt(String value) {
  final normalized = toLatinDigits(value.trim())
      .replaceAll(persianThousandsSeparator, '');
  return int.tryParse(normalized);
}

/// [double.tryParse] that first normalises Persian/Arabic digits, strips
/// [persianThousandsSeparator], and accepts the Persian decimal separator
/// '٫' (U+066B) as well as '.'. Trims surrounding whitespace. Returns null
/// when the text is not a number.
double? tryParsePersianDouble(String value) {
  final normalized = toLatinDigits(value.trim())
      .replaceAll(persianThousandsSeparator, '')
      .replaceAll('٫', '.');
  return double.tryParse(normalized);
}

/// Groups a base-10 digit string every 3 places from the right with
/// [persianThousandsSeparator]. [digits] must contain ASCII digits only
/// (see [toLatinDigits]).
String groupThousandsDigits(String digits) {
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i != 0 && (digits.length - i) % 3 == 0) {
      buffer.write(persianThousandsSeparator);
    }
    buffer.write(digits[i]);
  }
  return buffer.toString();
}

/// Groups the integer part of [value] with [persianThousandsSeparator],
/// leaving a fractional part (after a `.`, e.g. from `.toStringAsFixed(n)`)
/// untouched. Use for any displayed count/quantity that can plausibly run
/// into the thousands (bird counts, cumulative feed/water/weight) — plain
/// [toPersianDigits] alone never groups.
String groupThousands(String value) {
  final dotIndex = value.indexOf('.');
  if (dotIndex == -1) return groupThousandsDigits(value);
  final wholePart = groupThousandsDigits(value.substring(0, dotIndex));
  return '$wholePart${value.substring(dotIndex)}';
}
