import 'package:flutter/material.dart' show Color;

import 'tokens.dart';

/// The categorical palette for chart series that carry no good/bad meaning
/// (the expense pie's per-category slices) — see the reports chart-variety
/// design spec's "Color tokens" section. Its length is also the pie's slice
/// cap (`capCategoriesForChart`'s `maxSlices`), so a slice never lacks a
/// colour.
///
/// Shared by the on-screen pie (`ReportsScreen`) and the PDF export
/// (`report_pdf_charts.dart`) so an index maps to the same colour in both.
const chartSeriesPalette = <Color>[
  AppColors.chartSeries1,
  AppColors.chartSeries2,
  AppColors.chartSeries3,
  AppColors.chartSeries4,
  AppColors.chartSeries5,
  AppColors.chartSeries6,
];

/// Colour for the [index]th category (descending by amount). Indices past the
/// palette share the last colour — exactly the categories that
/// `capCategoriesForChart` folds into its final "other" slice, which is
/// assigned that same last colour. A negative index clamps to the first.
Color chartSeriesColor(int index) {
  if (index < 0) return chartSeriesPalette.first;
  if (index >= chartSeriesPalette.length) return chartSeriesPalette.last;
  return chartSeriesPalette[index];
}
