/// Truncates [moment] to the start of its calendar day in UTC.
///
/// Daily flock logs are one-per-calendar-day, so the stored `logDate` must be
/// a day, not an instant. Callers pass `DateTime.now()`; this is the single
/// place that turns it into the storage key.
DateTime utcDayKey(DateTime moment) {
  final utc = moment.toUtc();
  return DateTime.utc(utc.year, utc.month, utc.day);
}

/// The calendar day a user *picked*, as a UTC day key.
///
/// The Jalali picker returns local midnight. [utcDayKey] converts to UTC first,
/// so on a UTC+3:30 phone that would land on the previous day. A picked date
/// already *is* a calendar day, so keep its year/month/day as written.
/// Apply this at the controller boundary for every date a person chooses.
DateTime calendarDay(DateTime picked) =>
    DateTime.utc(picked.year, picked.month, picked.day);
