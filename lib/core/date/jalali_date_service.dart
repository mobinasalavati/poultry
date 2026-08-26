String formatJalali(DateTime date) {
  final result = _toJalali(date.toLocal().year, date.toLocal().month, date.toLocal().day);
  final formatted = '${result.year}/${result.month.toString().padLeft(2, '0')}/${result.day.toString().padLeft(2, '0')}';
  return _toPersianDigits(formatted);
}

final class JalaliDate {
  const JalaliDate(this.year, this.month, this.day);
  final int year;
  final int month;
  final int day;
}

JalaliDate _toJalali(int gy, int gm, int gd) {
  final gDaysInMonth = const [0, 31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31];
  var year = gy - 1600;
  var month = gm - 1;
  var day = gd - 1;
  var days = 365 * year + (year + 3) ~/ 4 - (year + 99) ~/ 100 + (year + 399) ~/ 400;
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

String _toPersianDigits(String value) {
  const latin = '0123456789';
  const persian = '۰۱۲۳۴۵۶۷۸۹';
  return value.split('').map((character) {
    final index = latin.indexOf(character);
    return index < 0 ? character : persian[index];
  }).join();
}
