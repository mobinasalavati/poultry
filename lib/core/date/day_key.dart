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

/// The calendar day a *stored* entry date shows on the farmer's phone.
///
/// New dates are saved as exact UTC-midnight day keys, which show as
/// themselves. Entries saved before calendar days existed hold the picked
/// local midnight (or the moment of saving) as an instant, which on a
/// UTC+3:30 phone is the previous UTC day: those show on their *local* day,
/// as the lists already render them. Forms prefill from this, so an unchanged
/// edit keeps the day the farmer sees.
DateTime shownDay(DateTime stored) {
  final utc = stored.toUtc();
  final isDayKey =
      utc.hour == 0 &&
      utc.minute == 0 &&
      utc.second == 0 &&
      utc.millisecond == 0 &&
      utc.microsecond == 0;
  if (isDayKey) return DateTime.utc(utc.year, utc.month, utc.day);
  final local = utc.toLocal();
  return DateTime.utc(local.year, local.month, local.day);
}
