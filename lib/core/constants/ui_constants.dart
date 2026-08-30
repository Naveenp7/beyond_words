/// UI-related constants for consistent spacing, sizing, and animation.
///
/// Following Material 3 guidelines with accessibility-first sizing.
class UIConstants {
  const UIConstants._();

  // ── Spacing (4dp grid system) ──
  static const double spacingXxs = 2.0;
  static const double spacingXs = 4.0;
  static const double spacingSm = 8.0;
  static const double spacingMd = 12.0;
  static const double spacingLg = 16.0;
  static const double spacingXl = 24.0;
  static const double spacingXxl = 32.0;
  static const double spacingXxxl = 48.0;

  // ── Border Radius ──
  static const double radiusSm = 8.0;
  static const double radiusMd = 12.0;
  static const double radiusLg = 16.0;
  static const double radiusXl = 24.0;
  static const double radiusFull = 999.0;

  // ── Touch Targets (WCAG 2.1 AA: minimum 44dp, we use 48dp) ──
  static const double minTouchTarget = 48.0;
  static const double largeTouchTarget = 56.0;
  static const double iconButtonSize = 48.0;

  // ── Icon Sizes ──
  static const double iconSm = 20.0;
  static const double iconMd = 24.0;
  static const double iconLg = 32.0;
  static const double iconXl = 48.0;
  static const double iconFeature = 64.0;

  // ── Elevation ──
  static const double elevationNone = 0.0;
  static const double elevationSm = 1.0;
  static const double elevationMd = 3.0;
  static const double elevationLg = 6.0;

  // ── Animation Durations ──
  static const Duration animFast = Duration(milliseconds: 150);
  static const Duration animNormal = Duration(milliseconds: 250);
  static const Duration animSlow = Duration(milliseconds: 400);
  static const Duration animVerySlow = Duration(milliseconds: 600);

  // ── Max Widths ──
  static const double maxContentWidth = 600.0;
  static const double maxCardWidth = 400.0;

  // ── Caption Display ──
  static const double captionMinFontSize = 18.0;
  static const double captionDefaultFontSize = 24.0;
  static const double captionMaxFontSize = 48.0;

  // ── Bottom Navigation ──
  static const double bottomNavHeight = 80.0;
}
