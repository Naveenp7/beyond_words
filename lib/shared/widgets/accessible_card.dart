import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/constants/ui_constants.dart';

/// Accessible card with proper semantics and tap feedback.
///
/// Wraps Material 3 Card with:
/// - Semantic labeling for screen readers
/// - Haptic feedback on tap
/// - Configurable elevation and corner radius
/// - Optional onTap handler
class AccessibleCard extends StatelessWidget {
  const AccessibleCard({
    super.key,
    required this.child,
    this.semanticLabel,
    this.onTap,
    this.padding,
    this.margin,
    this.color,
    this.elevation,
    this.borderRadius,
    this.border,
  });

  /// The card content.
  final Widget child;

  /// Semantic label for screen readers.
  final String? semanticLabel;

  /// Optional tap handler.
  final VoidCallback? onTap;

  /// Content padding inside the card.
  final EdgeInsetsGeometry? padding;

  /// Margin around the card.
  final EdgeInsetsGeometry? margin;

  /// Background color override.
  final Color? color;

  /// Shadow elevation override.
  final double? elevation;

  /// Corner radius override.
  final BorderRadiusGeometry? borderRadius;

  /// Optional border.
  final BoxBorder? border;

  @override
  Widget build(BuildContext context) {
    final effectiveRadius =
        borderRadius ?? BorderRadius.circular(UIConstants.radiusLg);

    Widget cardContent = Container(
      padding: padding ??
          const EdgeInsets.all(UIConstants.spacingLg),
      decoration: BoxDecoration(
        borderRadius: effectiveRadius,
        border: border,
      ),
      child: child,
    );

    if (onTap != null) {
      cardContent = InkWell(
        onTap: () {
          HapticFeedback.selectionClick();
          onTap?.call();
        },
        borderRadius: effectiveRadius as BorderRadius?,
        child: cardContent,
      );
    }

    return Semantics(
      label: semanticLabel,
      button: onTap != null,
      child: Card(
        margin: margin ?? const EdgeInsets.symmetric(
          horizontal: UIConstants.spacingLg,
          vertical: UIConstants.spacingSm,
        ),
        elevation: elevation ?? UIConstants.elevationSm,
        color: color,
        shape: RoundedRectangleBorder(borderRadius: effectiveRadius),
        clipBehavior: Clip.antiAlias,
        child: cardContent,
      ),
    );
  }
}
