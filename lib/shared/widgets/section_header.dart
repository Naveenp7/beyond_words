import 'package:flutter/material.dart';

import '../../core/constants/ui_constants.dart';

/// Consistent section header used across the app.
///
/// Provides a label with optional trailing action for
/// list sections, settings groups, etc.
class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.title,
    this.trailing,
    this.padding,
  });

  /// The section title text.
  final String title;

  /// Optional trailing widget (e.g., "See All" button).
  final Widget? trailing;

  /// Custom padding override.
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: padding ??
          const EdgeInsets.fromLTRB(
            UIConstants.spacingLg,
            UIConstants.spacingXl,
            UIConstants.spacingLg,
            UIConstants.spacingSm,
          ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            title,
            style: theme.textTheme.titleSmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.5,
            ),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}
