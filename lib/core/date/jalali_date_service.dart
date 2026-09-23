import 'package:shamsi_date/shamsi_date.dart';
import '../format/persian_numerals.dart';

String formatJalali(DateTime date) {
  final result = _toJalali(
    date.toLocal().year,
    date.toLocal().month,
    date.toLocal().day,
  );
  final formatted =
      '${result.year}/${result.month.toString().padLeft(2, '0')}/${result.day.toString().padLeft(2, '0')}';
  return toPersianDigits(formatted);
}

/// Formats a date range for display, e.g. '۱۴۰۵/۰۱/۰۱ تا ۱۴۰۵/۰۱/۳۱'.
String formatJalaliRange(DateTime start, DateTime end) =>
    '${formatJalali(start)} تا ${formatJalali(end)}';

final class JalaliDate {
  const JalaliDate(this.year, this.month, this.day);
  final int year;
  final int month;
  final int day;
}

/// The Jalali calendar date for [date] — the public entry point to the
/// conversion [formatJalali] already uses internally, exposed for callers
/// (e.g. chart axis labels) that need the year/month/day parts separately
/// rather than a pre-formatted string.
JalaliDate toJalaliDate(DateTime date) {
  final local = date.toLocal();
  return _toJalali(local.year, local.month, local.day);
}

const _jalaliMonthNames = [
  'فروردین',
  'اردیبهشت',
  'خرداد',
  'تیر',
  'مرداد',
  'شهریور',
  'مهر',
  'آبان',
  'آذر',
  'دی',
  'بهمن',
  'اسفند',
];

/// The Persian name of Jalali month [month] (1-12), e.g. 'فروردین'.
String jalaliMonthName(int month) => _jalaliMonthNames[month - 1];

/// e.g. 'فروردین ۱۴۰۵' — a report period's month label.
String formatJalaliMonthYear(DateTime date) {
  final jalali = toJalaliDate(date);
  return '${jalaliMonthName(jalali.month)} ${toPersianDigits('${jalali.year}')}';
}

/// e.g. '۱۴۰۵' — a report period's year label.
String formatJalaliYear(DateTime date) =>
    toPersianDigits('${toJalaliDate(date).year}');

/// A farmer-friendly label for a period spanning [start] to [endInclusive]
/// (the last day *in* the period, not an exclusive end) — e.g. '۱ تا ۷
/// فروردین ۱۴۰۵' when both days fall in the same Jalali month and year,
/// '۲۹ فروردین تا ۲ اردیبهشت ۱۴۰۵' when the range crosses a month boundary,
/// or '۲۷ اسفند ۱۴۰۴ تا ۳ فروردین ۱۴۰۵' when it crosses a year boundary too.
/// Used for the reports screen's weekly (and any other multi-day) period
/// label, where [formatJalaliRange]'s full `YYYY/MM/DD` form reads as too
/// technical for a week-at-a-glance display.
String formatJalaliDayRange(DateTime start, DateTime endInclusive) {
  final from = toJalaliDate(start);
  final to = toJalaliDate(endInclusive);
  final fromDay = toPersianDigits('${from.day}');
  final toDay = toPersianDigits('${to.day}');
  if (from.year == to.year && from.month == to.month) {
    return '$fromDay تا $toDay ${jalaliMonthName(to.month)} '
        '${toPersianDigits('${to.year}')}';
  }
  final sameYear = from.year == to.year;
  final fromLabel =
      '$fromDay ${jalaliMonthName(from.month)}'
      '${sameYear ? '' : ' ${toPersianDigits('${from.year}')}'}';
  final toLabel =
      '$toDay ${jalaliMonthName(to.month)} ${toPersianDigits('${to.year}')}';
  return '$fromLabel تا $toLabel';
}

JalaliDate _toJalali(int gy, int gm, int gd) {
  final gDaysInMonth = const [
    0,
    31,
    28,
    31,
    30,
    31,
    30,
    31,
    31,
    30,
    31,
    30,
    31,
  ];
  var year = gy - 1600;
  var month = gm - 1;
  var day = gd - 1;
  var days =
      365 * year + (year + 3) ~/ 4 - (year + 99) ~/ 100 + (year + 399) ~/ 400;
  for (var i = 0; i < month; i++) {
    days += gDaysInMonth[i + 1];
  }
  if (month > 1 && (gy % 4 == 0 && (gy % 100 != 0 || gy % 400 == 0))) days++;
  days += day;
  var jDays = days - 79;
  final jYear = 979 + 33 * (jDays ~/ 12053);
  jDays %= 12053;
  var jy = jYear + 4 * (jDays ~/ 1461);
  jDays %= 1461;
  if (jDays >= 366) {
    jy += (jDays - 1) ~/ 365;
    jDays = (jDays - 1) % 365;
  }
  final jm = jDays < 186 ? 1 + jDays ~/ 31 : 7 + (jDays - 186) ~/ 30;
  final jd = 1 + (jDays < 186 ? jDays % 31 : (jDays - 186) % 30);
  return JalaliDate(jy, jm, jd);
}

/// Parses a Jalali date string in `YYYY/MM/DD` form (Persian or ASCII
/// digits) into a UTC [DateTime], or null if the text isn't a valid Jalali
/// date — the wrong number of parts, non-numeric text, or an out-of-range
/// year/month/day (`Jalali(...)` itself validates and throws
/// [DateException] for those). The reverse of [formatJalali]'s own
/// separator convention; the entry point the Excel-import parser uses for
/// spreadsheet date cells.
DateTime? parseJalali(String text) {
  final parts = toLatinDigits(text).trim().split('/');
  if (parts.length != 3) return null;
  final year = int.tryParse(parts[0]);
  final month = int.tryParse(parts[1]);
  final day = int.tryParse(parts[2]);
  if (year == null || month == null || day == null) return null;
  try {
    return Jalali(year, month, day).toUtcDateTime();
  } on DateException {
    return null;
  }
}
