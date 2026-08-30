import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/constants/ui_constants.dart';

/// Quick action bar for rapid access to common tasks.
///
/// Displayed on the home screen below the greeting,
/// providing one-tap access to frequently used features.
class QuickActionBar extends StatelessWidget {
  const QuickActionBar({super.key, required this.actions});

  /// List of quick action items to display.
  final List<QuickAction> actions;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 100,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(
          horizontal: UIConstants.spacingLg,
        ),
        itemCount: actions.length,
        separatorBuilder: (_, __) =>
            const SizedBox(width: UIConstants.spacingMd),
        itemBuilder: (context, index) {
          final action = actions[index];
          return _QuickActionChip(action: action);
        },
      ),
    );
  }
}

/// Individual quick action chip.
class _QuickActionChip extends StatelessWidget {
  const _QuickActionChip({required this.action});

  final QuickAction action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Semantics(
      label: action.label,
      button: true,
      child: InkWell(
        onTap: () {
          HapticFeedback.selectionClick();
          action.onTap();
        },
        borderRadius: BorderRadius.circular(UIConstants.radiusMd),
        child: Container(
          width: 80,
          padding: const EdgeInsets.symmetric(
            vertical: UIConstants.spacingSm,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: action.color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(UIConstants.radiusMd),
                ),
                child: Icon(
                  action.icon,
                  color: action.color,
                  size: UIConstants.iconMd,
                ),
              ),
              const SizedBox(height: UIConstants.spacingXs),
              Text(
                action.label,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onSurface,
                ),
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Data class for a quick action item.
class QuickAction {
  const QuickAction({
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
}
