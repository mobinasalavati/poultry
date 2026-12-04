import '../../../core/date/day_key.dart';

/// The calendar day a stored date shows on the farmer's phone, as a UTC day
/// key (see [shownDay]).
DateTime reportDay(DateTime stored) => shownDay(stored);

/// The UTC day key of a local date's y/m/d.
DateTime dayKeyOf(DateTime local) =>
    DateTime.utc(local.year, local.month, local.day);

/// A UTC day key as the local midnight of the same y/m/d, which is what the
/// bucket helpers expect.
DateTime localMidnightOf(DateTime key) =>
    DateTime(key.year, key.month, key.day);
