import 'package:flutter/material.dart';

/// Curated color palette for Beyond Words.
///
/// Colors are chosen for:
/// - High contrast ratios (WCAG AAA where possible)
/// - Color-blind friendliness
/// - Calm, professional aesthetic appropriate for an assistive app
/// - Distinct module identity (speech=blue, reading=green, sound=amber)
class AppColors {
  const AppColors._();

  // ── Primary Palette (Calming Indigo) ──
  static const Color primary = Color(0xFF4F6BF0);
  static const Color primaryLight = Color(0xFF8B9DF5);
  static const Color primaryDark = Color(0xFF2A47C9);
  static const Color onPrimary = Color(0xFFFFFFFF);

  // ── Secondary Palette (Warm Teal) ──
  static const Color secondary = Color(0xFF2ABFBF);
  static const Color secondaryLight = Color(0xFF6ED7D7);
  static const Color secondaryDark = Color(0xFF1A8F8F);
  static const Color onSecondary = Color(0xFFFFFFFF);

  // ── Tertiary Palette (Soft Coral) ──
  static const Color tertiary = Color(0xFFF07A6B);
  static const Color tertiaryLight = Color(0xFFF5A99E);
  static const Color tertiaryDark = Color(0xFFC9534A);
  static const Color onTertiary = Color(0xFFFFFFFF);

  // ── Module Identity Colors ──
  /// Speech Assistant — trustworthy blue
  static const Color speechModule = Color(0xFF4F6BF0);
  static const Color speechModuleLight = Color(0xFFE8ECFD);

  /// Reading Assistant — calming green
  static const Color readingModule = Color(0xFF43A047);
  static const Color readingModuleLight = Color(0xFFE8F5E9);

  /// Sound Awareness — attention amber
  static const Color soundModule = Color(0xFFFFA726);
  static const Color soundModuleLight = Color(0xFFFFF3E0);

  /// AI Assistant — creative purple
  static const Color aiModule = Color(0xFF7E57C2);
  static const Color aiModuleLight = Color(0xFFEDE7F6);

  // ── Semantic Colors ──
  static const Color success = Color(0xFF2E7D32);
  static const Color successLight = Color(0xFFE8F5E9);
  static const Color warning = Color(0xFFED6C02);
  static const Color warningLight = Color(0xFFFFF4E5);
  static const Color error = Color(0xFFD32F2F);
  static const Color errorLight = Color(0xFFFDECEA);
  static const Color info = Color(0xFF0288D1);
  static const Color infoLight = Color(0xFFE1F5FE);

  // ── Neutral Colors ──
  static const Color backgroundLight = Color(0xFFF8F9FC);
  static const Color surfaceLight = Color(0xFFFFFFFF);
  static const Color textPrimaryLight = Color(0xFF1A1C2E);
  static const Color textSecondaryLight = Color(0xFF5A5D72);
  static const Color textTertiaryLight = Color(0xFF9196AB);
  static const Color dividerLight = Color(0xFFE4E6EF);

  static const Color backgroundDark = Color(0xFF121218);
  static const Color surfaceDark = Color(0xFF1E1E28);
  static const Color surfaceDarkElevated = Color(0xFF2A2A36);
  static const Color textPrimaryDark = Color(0xFFF0F0F5);
  static const Color textSecondaryDark = Color(0xFFB0B3C5);
  static const Color textTertiaryDark = Color(0xFF72758A);
  static const Color dividerDark = Color(0xFF3A3A48);

  // ── Reading Themes ──
  static const Color sepiaBackground = Color(0xFFF5EDDF);
  static const Color sepiaText = Color(0xFF5B4636);
  static const Color sepiaSurface = Color(0xFFFAF4EA);

  // ── High Contrast ──
  static const Color highContrastBackground = Color(0xFF000000);
  static const Color highContrastText = Color(0xFFFFFFFF);
  static const Color highContrastAccent = Color(0xFFFFFF00);
  static const Color highContrastSurface = Color(0xFF1A1A1A);

  // ── Theme-aware helpers ──

  /// True when the black-and-white (Monochrome) accent is active.
  static bool isMono(BuildContext context) {
    final p = Theme.of(context).colorScheme.primary;
    return (p.r - p.g).abs() < 0.02 && (p.g - p.b).abs() < 0.02;
  }

  /// A feature's identity colour, or plain ink under Monochrome. Urgent red is
  /// always kept because it carries meaning.
  static Color feature(BuildContext context, Color base) =>
      isMono(context) && base != critical ? Theme.of(context).colorScheme.onSurface : base;

  /// Soft container background for a module colour that works in both
  /// light and dark themes (replaces the fixed *Light colours on surfaces).
  static Color container(BuildContext context, Color base) {
    base = feature(context, base);
    final dark = Theme.of(context).brightness == Brightness.dark;
    return base.withValues(alpha: dark ? 0.18 : 0.12);
  }

  /// Foreground colour for a module colour that keeps contrast in dark mode.
  static Color onContainer(BuildContext context, Color base) {
    base = feature(context, base);
    final dark = Theme.of(context).brightness == Brightness.dark;
    if (!dark) return Color.lerp(base, Colors.black, 0.15)!;
    return Color.lerp(base, Colors.white, 0.35)!;
  }

  static const Color critical = Color(0xFFE53935);
}
