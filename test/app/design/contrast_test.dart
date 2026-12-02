import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/app/design/tokens.dart';

/// WCAG 2.x contrast ratio between two colours:
/// `(L1 + 0.05) / (L2 + 0.05)` where L1 is the relative luminance of the
/// lighter colour and L2 of the darker one. `Color.computeLuminance()`
/// already implements the WCAG relative-luminance formula.
double _contrastRatio(Color a, Color b) {
  final lighter = math.max(a.computeLuminance(), b.computeLuminance());
  final darker = math.min(a.computeLuminance(), b.computeLuminance());
  return (lighter + 0.05) / (darker + 0.05);
}

void main() {
  test('loss amount on green header stays readable', () {
    expect(
      _contrastRatio(AppColors.onPineLoss, AppColors.pine),
      greaterThanOrEqualTo(4.5),
    );
  });

  test('light text on the farm header meets 4.5:1', () {
    expect(
      _contrastRatio(AppColors.paperRaised, AppColors.pine),
      greaterThanOrEqualTo(4.5),
    );
  });

  test('ink on paper meets the 12:1 body-text target', () {
    final ratio = _contrastRatio(AppColors.ink, AppColors.paper);
    expect(ratio, greaterThanOrEqualTo(12.0));
  });

  test('inkMuted on paper meets the 4.5:1 minimum', () {
    final ratio = _contrastRatio(AppColors.inkMuted, AppColors.paper);
    expect(ratio, greaterThanOrEqualTo(4.5));
  });

  test('onAmber on amber meets the 4.5:1 minimum', () {
    final ratio = _contrastRatio(AppColors.onAmber, AppColors.amber);
    expect(ratio, greaterThanOrEqualTo(4.5));
  });

  test('pine on paper meets the 4.5:1 minimum', () {
    final ratio = _contrastRatio(AppColors.pine, AppColors.paper);
    expect(ratio, greaterThanOrEqualTo(4.5));
  });

  test('rust on paper meets the 4.5:1 minimum', () {
    final ratio = _contrastRatio(AppColors.rust, AppColors.paper);
    expect(ratio, greaterThanOrEqualTo(4.5));
  });

  test('chartSeries1 on paper meets the 4.5:1 minimum', () {
    final ratio = _contrastRatio(AppColors.chartSeries1, AppColors.paper);
    expect(ratio, greaterThanOrEqualTo(4.5));
  });

  test('chartSeries2 on paper meets the 4.5:1 minimum', () {
    final ratio = _contrastRatio(AppColors.chartSeries2, AppColors.paper);
    expect(ratio, greaterThanOrEqualTo(4.5));
  });

  test('chartSeries3 on paper meets the 4.5:1 minimum', () {
    final ratio = _contrastRatio(AppColors.chartSeries3, AppColors.paper);
    expect(ratio, greaterThanOrEqualTo(4.5));
  });

  test('chartSeries4 on paper meets the 4.5:1 minimum', () {
    final ratio = _contrastRatio(AppColors.chartSeries4, AppColors.paper);
    expect(ratio, greaterThanOrEqualTo(4.5));
  });

  test('chartSeries5 on paper meets the 4.5:1 minimum', () {
    final ratio = _contrastRatio(AppColors.chartSeries5, AppColors.paper);
    expect(ratio, greaterThanOrEqualTo(4.5));
  });

  test('chartSeries6 on paper meets the 4.5:1 minimum', () {
    final ratio = _contrastRatio(AppColors.chartSeries6, AppColors.paper);
    expect(ratio, greaterThanOrEqualTo(4.5));
  });
}
