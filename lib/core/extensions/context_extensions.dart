import 'package:flutter/material.dart';

/// Convenient extension methods on [BuildContext].
///
/// Reduces boilerplate when accessing theme, media query,
/// and navigation from widgets.
extension ContextExtensions on BuildContext {
  // ── Theme ──

  /// Current [ThemeData].
  ThemeData get theme => Theme.of(this);

  /// Current [ColorScheme].
  ColorScheme get colorScheme => theme.colorScheme;

  /// Current [TextTheme].
  TextTheme get textTheme => theme.textTheme;

  /// Whether the current theme is dark.
  bool get isDark => theme.brightness == Brightness.dark;

  // ── Media Query ──

  /// Current [MediaQueryData].
  MediaQueryData get mediaQuery => MediaQuery.of(this);

  /// Screen size.
  Size get screenSize => mediaQuery.size;

  /// Screen width.
  double get screenWidth => screenSize.width;

  /// Screen height.
  double get screenHeight => screenSize.height;

  /// Current text scale factor.
  double get textScaleFactor => mediaQuery.textScaler.scale(1.0);

  /// Bottom padding (safe area for navigation bar, etc.).
  double get bottomPadding => mediaQuery.padding.bottom;

  /// Top padding (safe area for status bar).
  double get topPadding => mediaQuery.padding.top;

  // ── Navigation ──

  /// Pop the current route.
  void pop<T>([T? result]) => Navigator.of(this).pop(result);

  // ── Snackbar ──

  /// Show a snackbar with [message].
  void showSnackBar(
    String message, {
    Duration duration = const Duration(seconds: 3),
    SnackBarAction? action,
  }) {
    ScaffoldMessenger.of(this).hideCurrentSnackBar();
    ScaffoldMessenger.of(this).showSnackBar(
      SnackBar(
        content: Text(message),
        duration: duration,
        action: action,
      ),
    );
  }

  /// Show an error snackbar with [message].
  void showErrorSnackBar(String message) {
    ScaffoldMessenger.of(this).hideCurrentSnackBar();
    ScaffoldMessenger.of(this).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: colorScheme.error,
      ),
    );
  }

  /// Show a success snackbar with [message].
  void showSuccessSnackBar(String message) {
    ScaffoldMessenger.of(this).hideCurrentSnackBar();
    ScaffoldMessenger.of(this).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(Icons.check_circle, color: colorScheme.onPrimary),
            const SizedBox(width: 8),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: const Color(0xFF2E7D32),
        duration: const Duration(seconds: 3),
      ),
    );
  }
}
