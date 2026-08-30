import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/constants/ui_constants.dart';

/// Feature module card for the home screen dashboard.
///
/// Displays a module with its icon, name, description,
/// and a visual accent color for identity.
///
/// Design: Large touch targets, high contrast, clear labels
/// to ensure accessibility-first navigation.
class ModuleCard extends StatelessWidget {
  const ModuleCard({
    super.key,
    required this.title,
    required this.description,
    required this.icon,
    required this.accentColor,
    required this.lightColor,
    required this.onTap,
    this.statusText,
    this.statusIcon,
  });

  /// Module title (e.g., "Speech Assistant").
  final String title;

  /// Brief description of the module's purpose.
  final String description;

  /// Module icon.
  final IconData icon;

  /// Module accent color for visual identity.
  final Color accentColor;

  /// Light variant of accent color for background.
  final Color lightColor;

  /// Tap callback to navigate to the module.
  final VoidCallback onTap;

  /// Optional status text (e.g., "Listening", "Active").
  final String? statusText;

  /// Optional status icon.
  final IconData? statusIcon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Semantics(
      label: '$title: $description',
      button: true,
      child: Card(
        elevation: UIConstants.elevationSm,
        margin: const EdgeInsets.symmetric(
          horizontal: UIConstants.spacingLg,
          vertical: UIConstants.spacingSm,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(UIConstants.radiusLg),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () {
            HapticFeedback.selectionClick();
            onTap();
          },
          child: Container(
            padding: const EdgeInsets.all(UIConstants.spacingLg),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: isDark
                    ? [
                        accentColor.withValues(alpha: 0.15),
                        accentColor.withValues(alpha: 0.05),
                      ]
                    : [
                        lightColor.withValues(alpha: 0.6),
                        lightColor.withValues(alpha: 0.2),
                      ],
              ),
            ),
            child: Row(
              children: [
                // Module icon
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: accentColor.withValues(alpha: isDark ? 0.25 : 0.15),
                    borderRadius: BorderRadius.circular(UIConstants.radiusMd),
                  ),
                  child: Icon(
                    icon,
                    size: UIConstants.iconLg,
                    color: accentColor,
                  ),
                ),
                const SizedBox(width: UIConstants.spacingLg),

                // Title and description
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              title,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          if (statusText != null) ...[
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: UIConstants.spacingSm,
                                vertical: UIConstants.spacingXxs,
                              ),
                              decoration: BoxDecoration(
                                color: accentColor.withValues(alpha: 0.15),
                                borderRadius:
                                    BorderRadius.circular(UIConstants.radiusSm),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (statusIcon != null) ...[
                                    Icon(
                                      statusIcon,
                                      size: 14,
                                      color: accentColor,
                                    ),
                                    const SizedBox(width: 4),
                                  ],
                                  Text(
                                    statusText!,
                                    style:
                                        theme.textTheme.labelSmall?.copyWith(
                                      color: accentColor,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: UIConstants.spacingXs),
                      Text(
                        description,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),

                // Chevron
                const SizedBox(width: UIConstants.spacingSm),
                Icon(
                  Icons.chevron_right_rounded,
                  color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.5),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
