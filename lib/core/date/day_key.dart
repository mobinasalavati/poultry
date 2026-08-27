/// Truncates [moment] to the start of its calendar day in UTC.
///
/// Daily flock logs are one-per-calendar-day, so the stored `logDate` must be
/// a day, not an instant. Callers pass `DateTime.now()`; this is the single
/// place that turns it into the storage key.
DateTime utcDayKey(DateTime moment) {
  final utc = moment.toUtc();
  return DateTime.utc(utc.year, utc.month, utc.day);
}
