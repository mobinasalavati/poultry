/// The earliest day whose end-of-day live-bird stock is below zero, or null.
///
/// Stock on a day is `initialBirds − Σ mortality(≤ day) − Σ sold(≤ day)`;
/// mortality and sales of one day are summed before the check, so a day on
/// which both together exceed stock is reported even if each fits alone.
/// Map keys are UTC day keys.
DateTime? firstNegativeStockDay({
  required int initialBirds,
  required Map<DateTime, int> mortalityByDay,
  required Map<DateTime, int> soldByDay,
}) {
  final days = <DateTime>{...mortalityByDay.keys, ...soldByDay.keys}.toList()
    ..sort();
  var stock = initialBirds;
  for (final day in days) {
    stock -= (mortalityByDay[day] ?? 0) + (soldByDay[day] ?? 0);
    if (stock < 0) return day;
  }
  return null;
}

/// Birds that left a cycle by sale: the sale rows when there are any, else the
/// legacy close-out snapshot (flocks closed before sales existed).
int cycleSoldBirds({required int salesBirds, required int? closeoutSoldBirds}) =>
    salesBirds > 0 ? salesBirds : (closeoutSoldBirds ?? 0);
