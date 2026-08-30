import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/ui_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../providers/settings_providers.dart';

/// Settings screen — central hub for all app configuration.
///
/// Phase 1 implements: Theme, Font, and Accessibility settings.
/// Remaining sections are shells that will be populated in later phases.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentTheme = ref.watch(themeModeProvider);
    final isDyslexicFont = ref.watch(useDyslexicFontProvider);
    final fontScale = ref.watch(fontScaleProvider);
    final isHighContrast = ref.watch(highContrastProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(
          vertical: UIConstants.spacingMd,
        ),
        children: [
          // ── Appearance Section ──
          const _SectionHeader(title: 'Appearance', icon: Icons.palette_outlined),
          _ThemeSelector(
            currentTheme: currentTheme,
            onThemeSelected: (mode) {
              ref.read(themeModeProvider.notifier).setThemeMode(mode);
            },
          ),
          const Divider(),

          // ── Font Settings Section ──
          const _SectionHeader(title: 'Font & Text', icon: Icons.text_fields_rounded),
          SwitchListTile(
            title: const Text('OpenDyslexic Font'),
            subtitle: const Text(
              'Use a font designed for readers with dyslexia',
            ),
            value: isDyslexicFont,
            onChanged: (_) {
              ref.read(useDyslexicFontProvider.notifier).toggle();
            },
          ),
          ListTile(
            title: const Text('Text Size'),
            subtitle: Text('Scale: ${(fontScale * 100).round()}%'),
            trailing: SizedBox(
              width: 200,
              child: Slider(
                value: fontScale,
                min: 0.8,
                max: 2.0,
                divisions: 12,
                label: '${(fontScale * 100).round()}%',
                onChanged: (value) {
                  ref.read(fontScaleProvider.notifier).setScale(value);
                },
              ),
            ),
          ),
          const Divider(),

          // ── Accessibility Section ──
          const _SectionHeader(
            title: 'Accessibility',
            icon: Icons.accessibility_new_rounded,
          ),
          SwitchListTile(
            title: const Text('High Contrast'),
            subtitle: const Text(
              'Maximum contrast for visually impaired users',
            ),
            value: isHighContrast,
            onChanged: (_) {
              ref.read(highContrastProvider.notifier).toggle();
            },
          ),
          const Divider(),

          // ── Module Settings (shells for future phases) ──
          const _SectionHeader(
            title: 'Module Settings',
            icon: Icons.tune_rounded,
          ),
          _SettingsTile(
            icon: Icons.mic_rounded,
            title: 'Speech Settings',
            subtitle: 'Language, model, captions',
            onTap: () => _showComingSoon(context),
          ),
          _SettingsTile(
            icon: Icons.auto_stories_rounded,
            title: 'Reading Settings',
            subtitle: 'Font, spacing, themes, ruler',
            onTap: () => _showComingSoon(context),
          ),
          _SettingsTile(
            icon: Icons.hearing_rounded,
            title: 'Sound Settings',
            subtitle: 'Alerts, sensitivity, sounds',
            onTap: () => _showComingSoon(context),
          ),
          _SettingsTile(
            icon: Icons.smart_toy_rounded,
            title: 'AI Settings',
            subtitle: 'API key, model, temperature',
            onTap: () => _showComingSoon(context),
          ),
          const Divider(),

          // ── Data Section ──
          const _SectionHeader(title: 'Data', icon: Icons.storage_rounded),
          _SettingsTile(
            icon: Icons.upload_rounded,
            title: 'Export Data',
            subtitle: 'Back up your preferences and history',
            onTap: () => _showComingSoon(context),
          ),
          _SettingsTile(
            icon: Icons.download_rounded,
            title: 'Import Data',
            subtitle: 'Restore from a backup',
            onTap: () => _showComingSoon(context),
          ),
          const Divider(),

          // ── About Section ──
          const _SectionHeader(title: 'About', icon: Icons.info_outlined),
          const ListTile(
            title: Text('Beyond Words'),
            subtitle: Text('Version 1.0.0 • AI-Powered Assistive Platform'),
          ),

          const SizedBox(height: UIConstants.spacingXxxl),
        ],
      ),
    );
  }

  void _showComingSoon(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('This setting will be available in an upcoming update.'),
        duration: Duration(seconds: 2),
      ),
    );
  }
}

/// Section header widget for settings groups.
class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, required this.icon});

  final String title;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        UIConstants.spacingLg,
        UIConstants.spacingLg,
        UIConstants.spacingLg,
        UIConstants.spacingXs,
      ),
      child: Row(
        children: [
          Icon(
            icon,
            size: UIConstants.iconSm,
            color: theme.colorScheme.primary,
          ),
          const SizedBox(width: UIConstants.spacingSm),
          Text(
            title,
            style: theme.textTheme.titleSmall?.copyWith(
              color: theme.colorScheme.primary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

/// Theme selector widget showing all available themes.
class _ThemeSelector extends StatelessWidget {
  const _ThemeSelector({
    required this.currentTheme,
    required this.onThemeSelected,
  });

  final AppThemeMode currentTheme;
  final ValueChanged<AppThemeMode> onThemeSelected;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: UIConstants.spacingLg,
        vertical: UIConstants.spacingSm,
      ),
      child: Row(
        children: AppThemeMode.values.map((mode) {
          final isSelected = mode == currentTheme;
          return Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: UIConstants.spacingXs,
              ),
              child: _ThemeChip(
                label: _themeName(mode),
                icon: _themeIcon(mode),
                isSelected: isSelected,
                onTap: () => onThemeSelected(mode),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  String _themeName(AppThemeMode mode) {
    return switch (mode) {
      AppThemeMode.light => 'Light',
      AppThemeMode.dark => 'Dark',
      AppThemeMode.sepia => 'Sepia',
      AppThemeMode.highContrast => 'High\nContrast',
    };
  }

  IconData _themeIcon(AppThemeMode mode) {
    return switch (mode) {
      AppThemeMode.light => Icons.light_mode_rounded,
      AppThemeMode.dark => Icons.dark_mode_rounded,
      AppThemeMode.sepia => Icons.menu_book_rounded,
      AppThemeMode.highContrast => Icons.contrast_rounded,
    };
  }
}

/// Individual theme selection chip.
class _ThemeChip extends StatelessWidget {
  const _ThemeChip({
    required this.label,
    required this.icon,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Material(
      color: isSelected ? colorScheme.primaryContainer : Colors.transparent,
      borderRadius: BorderRadius.circular(UIConstants.radiusMd),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(UIConstants.radiusMd),
        child: Container(
          padding: const EdgeInsets.symmetric(
            vertical: UIConstants.spacingMd,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(UIConstants.radiusMd),
            border: Border.all(
              color: isSelected
                  ? colorScheme.primary
                  : colorScheme.outlineVariant,
              width: isSelected ? 2 : 1,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: UIConstants.iconMd,
                color: isSelected
                    ? colorScheme.primary
                    : colorScheme.onSurfaceVariant,
              ),
              const SizedBox(height: UIConstants.spacingXs),
              Text(
                label,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: isSelected
                      ? colorScheme.primary
                      : colorScheme.onSurfaceVariant,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Reusable settings tile with icon, title, subtitle, and tap action.
class _SettingsTile extends StatelessWidget {
  const _SettingsTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon),
      title: Text(title),
      subtitle: Text(subtitle),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: onTap,
    );
  }
}
