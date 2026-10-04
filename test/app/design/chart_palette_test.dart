import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/app/design/chart_palette.dart';
import 'package:poultryfarm/app/design/tokens.dart';

void main() {
  group('chartSeriesPalette', () {
    test('is the six chartSeries tokens in order', () {
      expect(chartSeriesPalette, const [
        AppColors.chartSeries1,
        AppColors.chartSeries2,
        AppColors.chartSeries3,
        AppColors.chartSeries4,
        AppColors.chartSeries5,
        AppColors.chartSeries6,
      ]);
    });
  });

  group('chartSeriesColor', () {
    test('maps each in-range index to its palette entry', () {
      for (var i = 0; i < chartSeriesPalette.length; i++) {
        expect(chartSeriesColor(i), chartSeriesPalette[i]);
      }
    });

    test('clamps indices past the palette to the last colour', () {
      final last = chartSeriesPalette.last;
      expect(chartSeriesColor(chartSeriesPalette.length), last);
      expect(chartSeriesColor(99), last);
    });

    test('clamps negative indices to the first colour', () {
      expect(chartSeriesColor(-1), chartSeriesPalette.first);
    });
  });
}
