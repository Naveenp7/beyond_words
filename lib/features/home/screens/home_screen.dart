import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/ui_constants.dart';
import '../../../core/router/route_names.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/section_header.dart';
import '../widgets/module_card.dart';
import '../widgets/quick_action_bar.dart';

/// Home screen — the main dashboard of Beyond Words.
///
/// Provides an overview of all modules with quick access
/// to common tasks. Designed to be clean, uncluttered,
/// and immediately understandable for users of all abilities.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Beyond Words',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              'Your Accessibility Assistant',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        toolbarHeight: 72,
        actions: [
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            tooltip: 'Settings',
            onPressed: () => context.pushNamed(RouteNames.settings),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: UIConstants.spacingXxxl),
        children: [
          const SizedBox(height: UIConstants.spacingSm),

          // ── Quick Actions ──
          const SectionHeader(title: 'QUICK ACTIONS'),
          const SizedBox(height: UIConstants.spacingSm),
          QuickActionBar(
            actions: [
              QuickAction(
                label: 'Captions',
                icon: Icons.closed_caption_rounded,
                color: AppColors.speechModule,
                onTap: () => context.goNamed(RouteNames.speech),
              ),
              QuickAction(
                label: 'Scan Text',
                icon: Icons.document_scanner_rounded,
                color: AppColors.readingModule,
                onTap: () => context.goNamed(RouteNames.reading),
              ),
              QuickAction(
                label: 'Sounds',
                icon: Icons.graphic_eq_rounded,
                color: AppColors.soundModule,
                onTap: () => context.goNamed(RouteNames.sound),
              ),
              QuickAction(
                label: 'Ask AI',
                icon: Icons.auto_awesome_rounded,
                color: AppColors.aiModule,
                onTap: () => context.goNamed(RouteNames.ai),
              ),
            ],
          ),

          const SizedBox(height: UIConstants.spacingSm),

          // ── Modules ──
          const SectionHeader(title: 'MODULES'),
          const SizedBox(height: UIConstants.spacingXs),

          ModuleCard(
            title: 'Speech Assistant',
            description:
                'Live speech-to-text captions with translation support. '
                'Perfect for conversations, lectures, and meetings.',
            icon: Icons.mic_rounded,
            accentColor: AppColors.speechModule,
            lightColor: AppColors.speechModuleLight,
            onTap: () => context.goNamed(RouteNames.speech),
          ),

          ModuleCard(
            title: 'Reading Assistant',
            description:
                'Extract text from images and customize your reading '
                'experience with dyslexia-friendly fonts and colors.',
            icon: Icons.auto_stories_rounded,
            accentColor: AppColors.readingModule,
            lightColor: AppColors.readingModuleLight,
            onTap: () => context.goNamed(RouteNames.reading),
          ),

          ModuleCard(
            title: 'Sound Awareness',
            description:
                'Detect important sounds like alarms, doorbells, and '
                'baby cries with instant visual and haptic alerts.',
            icon: Icons.hearing_rounded,
            accentColor: AppColors.soundModule,
            lightColor: AppColors.soundModuleLight,
            onTap: () => context.goNamed(RouteNames.sound),
          ),

          ModuleCard(
            title: 'AI Assistant',
            description:
                'Ask questions, simplify text, get summaries, and more '
                'with an AI-powered chat assistant.',
            icon: Icons.smart_toy_rounded,
            accentColor: AppColors.aiModule,
            lightColor: AppColors.aiModuleLight,
            onTap: () => context.goNamed(RouteNames.ai),
            statusText: 'Online',
            statusIcon: Icons.cloud_outlined,
          ),

          const SizedBox(height: UIConstants.spacingXl),

          // ── Accessibility tip ──
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: UIConstants.spacingLg,
            ),
            child: Card(
              elevation: 0,
              color: theme.colorScheme.primaryContainer.withValues(alpha: 0.3),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(UIConstants.radiusMd),
              ),
              child: Padding(
                padding: const EdgeInsets.all(UIConstants.spacingLg),
                child: Row(
                  children: [
                    Icon(
                      Icons.lightbulb_outline_rounded,
                      color: theme.colorScheme.primary,
                      size: UIConstants.iconMd,
                    ),
                    const SizedBox(width: UIConstants.spacingMd),
                    Expanded(
                      child: Text(
                        'Tip: Go to Settings to customize fonts, colors, '
                        'and accessibility options for your needs.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
