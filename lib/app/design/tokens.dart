import 'package:flutter/material.dart';

/// Shared cream, pine and wheat palette.
abstract final class AppColors {
  /// App background — warm paper white.
  static const paper = Color(0xFFF3F8F1);

  /// Ledger rows and input fields sitting on [paper].
  static const mint = Color(0xFFE7F3E8);

  static const paperRaised = Color(0xFFFFFFFF);

  /// Primary text — warm near-black.
  static const ink = Color(0xFF17140F);

  /// Secondary text, labels.
  static const inkMuted = Color(0xFF46525E);

  /// Hairline dividers, input borders.
  static const rule = Color(0xFFDCE7DE);

  /// Primary actions, the day band.
  static const amber = Color(0xFFE4B642);

  /// Pressed state for [amber].
  static const amberDeep = Color(0xFFCCA235);

  /// Positive: profit, healthy, completed.
  static const pine = Color(0xFF176B4B);

  /// Negative: loss, overdue, mortality alerts, errors.
  static const rust = Color(0xFF9B1C1C);

  /// Readable loss figures on the green report header.
  static const onPineLoss = Color(0xFFFFD6CE);

  /// Text on [amber] / [amberDeep]. Bright yellow fails contrast with white
  /// text (~1.8:1), so this is dark ink instead (~11.5:1 against [amber]).
  static const onAmber = Color(0xFF17140F);

  /// Chart series 1 of 6 — muted terracotta/clay. Categorical fill for chart
  /// series only (e.g. pie-slice colours); not a semantic positive/negative
  /// colour like [pine]/[rust]. ~4.7:1 contrast against [paper].
  static const chartSeries1 = Color(0xFFB2532D);

  /// Chart series 2 of 6 — muted ochre/gold. ~5.3:1 contrast against [paper].
  static const chartSeries2 = Color(0xFF7E6415);

  /// Chart series 3 of 6 — muted olive. ~5.4:1 contrast against [paper].
  static const chartSeries3 = Color(0xFF5F6B1F);

  /// Chart series 4 of 6 — muted slate blue. ~6.6:1 contrast against
  /// [paper].
  static const chartSeries4 = Color(0xFF3F5C73);

  /// Chart series 5 of 6 — muted plum/mauve. ~6.5:1 contrast against
  /// [paper].
  static const chartSeries5 = Color(0xFF7A4A6B);

  /// Chart series 6 of 6 — muted umber/brown. ~7.3:1 contrast against
  /// [paper].
  static const chartSeries6 = Color(0xFF6E4A2E);
}

/// Design-system spacing tokens (Plan 010).
abstract final class AppSpacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;
  static const double xxxl = 48;

  static const double screenPadding = 16;
  static const double radius = 16;
  static const double cardRadius = 20;

  static const double targetPrimary = 52;
  static const double targetSecondary = 48;
  static const double targetMin = 48;
}

/// Design-system type-scale tokens (Plan 010).
abstract final class AppTypography {
  /// The large day-count number on the day band.
  static const dayNumber = TextStyle(
    fontSize: 32,
    fontWeight: FontWeight.w900,
    height: 1.0,
    fontFeatures: [FontFeature.tabularFigures()],
  );

  /// Headline metric figures (e.g. balances, counts).
  static const metric = TextStyle(
    fontSize: 20,
    fontWeight: FontWeight.w500,
    height: 1.1,
    fontFeatures: [FontFeature.tabularFigures()],
  );

  static const balance = TextStyle(
    fontSize: 22,
    fontWeight: FontWeight.w500,
    height: 1.2,
    fontFeatures: [FontFeature.tabularFigures()],
  );
  static const compactMetric = TextStyle(
    fontSize: 18,
    fontWeight: FontWeight.w500,
    height: 1.2,
    fontFeatures: [FontFeature.tabularFigures()],
  );

  static const amount = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w500,
    height: 1.4,
    fontFeatures: [FontFeature.tabularFigures()],
  );

  /// Section/screen titles.
  static const title = TextStyle(
    fontSize: 18,
    fontWeight: FontWeight.w700,
    height: 1.3,
    fontFeatures: [FontFeature.tabularFigures()],
  );

  /// Body copy.
  static const body = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w400,
    height: 1.4,
    fontFeatures: [FontFeature.tabularFigures()],
  );

  /// Field labels and secondary annotations.
  static const label = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w500,
    height: 1.3,
    fontFeatures: [FontFeature.tabularFigures()],
  );

  /// Button / actionable text.
  static const action = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w700,
    height: 1.2,
    fontFeatures: [FontFeature.tabularFigures()],
  );
}

/// Display default for the broiler cycle length (days), used by the day
/// band and similar UI until a per-flock cycle length field exists in the
/// database schema. Not persisted anywhere — a later plan's job.
const defaultBroilerCycleDays = 42;
