import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/core/format/persian_numerals.dart';

void main() {
  test('toLatinDigits converts Persian-Indic digits', () {
    expect(toLatinDigits('۱۲۰'), '120');
  });

  test('toLatinDigits converts Arabic-Indic digits', () {
    expect(toLatinDigits('١٢٠'), '120');
  });

  test('toLatinDigits leaves ASCII digits unchanged', () {
    expect(toLatinDigits('120'), '120');
  });

  test('toPersianDigits converts ASCII digits', () {
    expect(toPersianDigits('1250'), '۱۲۵۰');
  });

  test('toPersianDigits leaves non-digit characters untouched', () {
    expect(toPersianDigits('1404/01/01'), '۱۴۰۴/۰۱/۰۱');
  });

  test('tryParsePersianInt parses Persian-Indic digits', () {
    expect(tryParsePersianInt('۱۲۰'), 120);
  });

  test('tryParsePersianInt trims surrounding whitespace', () {
    expect(tryParsePersianInt(' ۱۲۰ '), 120);
  });

  test('tryParsePersianInt returns null for empty input', () {
    expect(tryParsePersianInt(''), isNull);
  });

  test('tryParsePersianInt returns null for non-numeric input', () {
    expect(tryParsePersianInt('abc'), isNull);
  });

  test('tryParsePersianDouble parses the Persian decimal separator', () {
    expect(tryParsePersianDouble('۲٫۵'), 2.5);
  });

  test('tryParsePersianDouble parses ASCII decimals', () {
    expect(tryParsePersianDouble('2.5'), 2.5);
  });

  test('tryParsePersianDouble returns null for empty input', () {
    expect(tryParsePersianDouble(''), isNull);
  });

  test('round trips through toPersianDigits and toLatinDigits', () {
    expect(toLatinDigits(toPersianDigits('9876543210')), '9876543210');
  });
}
