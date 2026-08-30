import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/constants/ui_constants.dart';

/// Accessible button with enforced minimum touch target,
/// haptic feedback, and semantic labeling.
///
/// Design decisions:
/// - Minimum 48dp touch target (WCAG 2.1 AA)
/// - HapticFeedback on press for sensory confirmation
/// - Required [semanticLabel] for screen readers
/// - Support for loading and disabled states
class AccessibleButton extends StatelessWidget {
  const AccessibleButton({
    super.key,
    required this.onPressed,
    required this.child,
    required this.semanticLabel,
    this.icon,
    this.isLoading = false,
    this.isEnabled = true,
    this.style,
    this.fullWidth = false,
  });

  /// Called when the button is pressed.
  final VoidCallback? onPressed;

  /// The button's child widget (usually [Text]).
  final Widget child;

  /// Semantic label for screen readers.
  final String semanticLabel;

  /// Optional leading icon.
  final IconData? icon;

  /// Whether the button is in a loading state.
  final bool isLoading;

  /// Whether the button is enabled.
  final bool isEnabled;

  /// Custom button style override.
  final ButtonStyle? style;

  /// Whether the button should expand to full width.
  final bool fullWidth;

  @override
  Widget build(BuildContext context) {
    final effectiveOnPressed = isEnabled && !isLoading
        ? () {
            HapticFeedback.lightImpact();
            onPressed?.call();
          }
        : null;

    Widget button;

    if (icon != null) {
      button = FilledButton.icon(
        onPressed: effectiveOnPressed,
        icon: isLoading
            ? const _ButtonLoader()
            : Icon(icon),
        label: child,
        style: style,
      );
    } else {
      button = FilledButton(
        onPressed: effectiveOnPressed,
        style: style,
        child: isLoading
            ? const _ButtonLoader()
            : child,
      );
    }

    return Semantics(
      label: semanticLabel,
      button: true,
      enabled: isEnabled && !isLoading,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          minHeight: UIConstants.minTouchTarget,
          minWidth: fullWidth ? double.infinity : UIConstants.minTouchTarget,
        ),
        child: fullWidth
            ? SizedBox(width: double.infinity, child: button)
            : button,
      ),
    );
  }
}

/// Small loading indicator for inside buttons.
class _ButtonLoader extends StatelessWidget {
  const _ButtonLoader();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: UIConstants.iconSm,
      height: UIConstants.iconSm,
      child: CircularProgressIndicator(
        strokeWidth: 2,
        valueColor: AlwaysStoppedAnimation<Color>(
          Theme.of(context).colorScheme.onPrimary,
        ),
      ),
    );
  }
}
