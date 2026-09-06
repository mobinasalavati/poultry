import 'package:flutter/material.dart';

import 'design/tokens.dart';

abstract final class AppTheme {
  /// The single font family for the whole app. Persian-only UI, so there is
  /// no Latin fallback family by design.
  static const fontFamily = 'Vazirmatn';

  static ThemeData build() {
    // Plan 010's palette has ten tokens; Material's ColorScheme has many more
    // named roles. Roles named explicitly by the plan are set from their
    // named token. Roles left for judgment below are documented in the
    // task-2 report — see that file for the full reasoning, this comment
    // only flags the non-obvious ones inline.
    const colorScheme = ColorScheme.light(
      primary: AppColors.amber,
      onPrimary: AppColors.onAmber,
      // secondary/tertiary: kept off `pine`/`rust` deliberately — those are
      // reserved as semantic status colours (profit/loss, healthy/overdue)
      // used directly by screens, not generic theme accents. Using them
      // here would let generic Material widgets (chips, FABs, toggles)
      // pick up "profit green" or "loss red" with no semantic meaning.
      secondary: AppColors.ink,
      onSecondary: AppColors.paper,
      tertiary: AppColors.amberDeep,
      onTertiary: AppColors.onAmber,
      error: AppColors.rust,
      onError: AppColors.onAmber,
      surface: AppColors.paper,
      onSurface: AppColors.ink,
      onSurfaceVariant: AppColors.inkMuted,
      // `paper` is the dimmer/base tone, `paperRaised` the brighter/raised
      // one; the surfaceDim/Bright and surfaceContainer* ramp is built from
      // exactly those two tones, in the direction that already matches
      // their names (paper is literally slightly darker than paperRaised).
      surfaceDim: AppColors.paper,
      surfaceContainerLowest: AppColors.paper,
      surfaceContainerLow: AppColors.paper,
      surfaceContainer: AppColors.paperRaised,
      surfaceContainerHigh: AppColors.paperRaised,
      surfaceContainerHighest: AppColors.paperRaised,
      surfaceBright: AppColors.paperRaised,
      outline: AppColors.rule,
      outlineVariant: AppColors.rule,
      shadow: AppColors.ink,
      scrim: AppColors.ink,
      // No elevation exists anywhere in this theme, but a handful of
      // un-themed M3 widgets (Dialog, BottomSheet, PopupMenu, Drawer) still
      // carry a non-zero default elevation and would otherwise tint
      // themselves with `primary` (amber) via the M3 surface-tint effect.
      // Transparent isn't a token, it's the semantic "off" state for a
      // tint colour, matching the plan's "no elevation" constraint.
      surfaceTint: Colors.transparent,
    );

    final base = ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      fontFamily: fontFamily,
    );

    return base.copyWith(
      scaffoldBackgroundColor: AppColors.paper,
      textTheme: base.textTheme
          .apply(fontFamily: fontFamily)
          .copyWith(
            // Material has three "title" slots; this design system has one
            // title role, so all three collapse onto it. Colour is set
            // explicitly (AppColors.ink/inkMuted) because `.copyWith`
            // replaces the whole TextStyle wholesale rather than merging —
            // an AppTypography style with no colour of its own would
            // otherwise silently drop the colour `ThemeData()`'s default
            // typography had already derived from the ColorScheme, falling
            // back to the engine's default near-black instead of the
            // design system's actual ink tokens (found during Task 7's
            // review, fixed here since every screen inherits this).
            titleLarge: AppTypography.title.copyWith(
              color: AppColors.ink,
              fontFamily: fontFamily,
            ),
            titleMedium: AppTypography.title.copyWith(
              color: AppColors.ink,
              fontFamily: fontFamily,
            ),
            titleSmall: AppTypography.title.copyWith(
              color: AppColors.ink,
              fontFamily: fontFamily,
            ),
            bodyLarge: AppTypography.body.copyWith(
              color: AppColors.ink,
              fontFamily: fontFamily,
            ),
            bodyMedium: AppTypography.body.copyWith(
              color: AppColors.ink,
              fontFamily: fontFamily,
            ),
            // bodySmall is intentionally left inheriting the Vazirmatn-only
            // base style: the design system has no "small body" role, and
            // forcing it onto `label` would conflate generic small body
            // copy with the semantically distinct "field label" role.
            // labelLarge/Medium/Small default to inkMuted, matching the
            // `label` role's own definition ("the small label above a
            // metric, inkMuted") — a caller styling a metric's own label
            // value in a different colour still overrides this explicitly.
            labelLarge: AppTypography.label.copyWith(
              color: AppColors.inkMuted,
              fontFamily: fontFamily,
            ),
            labelMedium: AppTypography.label.copyWith(
              color: AppColors.inkMuted,
              fontFamily: fontFamily,
            ),
            labelSmall: AppTypography.label.copyWith(
              color: AppColors.inkMuted,
              fontFamily: fontFamily,
            ),
            // display*/headline* have no design-system role either and are
            // left as the Vazirmatn-only base style; none of the widgets
            // themed in this task reference them.
          ),
      primaryTextTheme: base.primaryTextTheme.apply(fontFamily: fontFamily),
      materialTapTargetSize: MaterialTapTargetSize.padded,
      visualDensity: VisualDensity.standard,
      dividerTheme: const DividerThemeData(
        color: AppColors.rule,
        thickness: 1,
        space: 0,
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: AppColors.paperRaised,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radius),
          side: const BorderSide(color: AppColors.rule),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(AppSpacing.targetPrimary),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppSpacing.radius),
          ),
          textStyle: AppTypography.action.copyWith(fontFamily: fontFamily),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          minimumSize: const Size.fromHeight(AppSpacing.targetPrimary),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppSpacing.radius),
          ),
          textStyle: AppTypography.action.copyWith(fontFamily: fontFamily),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.paperRaised,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.lg,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radius),
          borderSide: const BorderSide(color: AppColors.rule),
        ),
        // Set explicitly (not just relying on `border` as the fallback) so
        // the resting/enabled state is guaranteed to render in `rule`
        // regardless of Flutter's per-state default-border derivation.
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radius),
          borderSide: const BorderSide(color: AppColors.rule),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radius),
          borderSide: const BorderSide(color: AppColors.amber, width: 2),
        ),
      ),
      // NOTE: NavigationBarThemeData has no native "top border" property.
      // The 1px top rule in `AppColors.rule` cannot be expressed here; it
      // is deferred to whichever widget hosts the NavigationBar in a later
      // task (e.g. a 1px-top-bordered Container wrapping it). See the
      // task-2 report for the full reasoning.
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppColors.paperRaised,
        indicatorColor: AppColors.amber,
        elevation: 0,
        labelTextStyle: WidgetStatePropertyAll(
          AppTypography.label.copyWith(fontFamily: fontFamily),
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.paper,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: AppTypography.title.copyWith(fontFamily: fontFamily),
      ),
    );
  }
}
