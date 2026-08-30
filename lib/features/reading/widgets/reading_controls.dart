import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/ui_constants.dart';
import '../providers/reading_providers.dart';

/// Personalization panel offering dyslexic support, layout options,
/// custom rulers, highlights, and speech control.
class ReadingControls extends ConsumerWidget {
  const ReadingControls({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    
    final prefs = ref.watch(readingPreferencesProvider);
    final notifier = ref.read(readingPreferencesProvider.notifier);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(UIConstants.spacingLg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Reading Personalization',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
          const SizedBox(height: UIConstants.spacingMd),

          // ── Theme Selector ──
          Text('Theme', style: theme.textTheme.labelMedium),
          const SizedBox(height: UIConstants.spacingXs),
          Row(
            children: ReadingTheme.values.map((t) {
              final isSelected = prefs.readingTheme == t;
              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: ChoiceChip(
                    label: Text(t.name.toUpperCase()),
                    selected: isSelected,
                    onSelected: (_) => notifier.updateReadingTheme(t),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: UIConstants.spacingLg),

          // ── Dyslexic Font Toggler ──
          SwitchListTile(
            title: const Text('OpenDyslexic Font'),
            subtitle: const Text('Reduces reading errors and improves focus'),
            contentPadding: EdgeInsets.zero,
            value: prefs.fontFamily == 'OpenDyslexic',
            onChanged: (val) {
              notifier.updateFontFamily(val ? 'OpenDyslexic' : 'Inter');
            },
          ),

          // ── Font Size Slider ──
          Text('Text Size (${prefs.fontSize.round()}px)', style: theme.textTheme.labelMedium),
          Slider(
            value: prefs.fontSize,
            min: 14,
            max: 36,
            divisions: 22,
            onChanged: notifier.updateFontSize,
          ),

          // ── Line Height Slider ──
          Text('Line Spacing (${prefs.lineHeight.toStringAsFixed(1)}x)', style: theme.textTheme.labelMedium),
          Slider(
            value: prefs.lineHeight,
            min: 1.2,
            max: 2.5,
            divisions: 13,
            onChanged: notifier.updateLineHeight,
          ),

          // ── Letter Spacing Slider ──
          Text('Letter Spacing (${prefs.letterSpacing.toStringAsFixed(1)}px)', style: theme.textTheme.labelMedium),
          Slider(
            value: prefs.letterSpacing,
            max: 6.0,
            divisions: 12,
            onChanged: notifier.updateLetterSpacing,
          ),

          // ── Word Spacing Slider ──
          Text('Word Spacing (${prefs.wordSpacing.toStringAsFixed(1)}px)', style: theme.textTheme.labelMedium),
          Slider(
            value: prefs.wordSpacing,
            max: 10.0,
            divisions: 20,
            onChanged: notifier.updateWordSpacing,
          ),

          const Divider(),

          // ── Focus Aids ──
          Text('Focus Aids', style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: UIConstants.spacingSm),

          // ── Reading Ruler Toggle ──
          SwitchListTile(
            title: const Text('Reading Ruler'),
            subtitle: const Text('Dims background to focus on active lines'),
            contentPadding: EdgeInsets.zero,
            value: prefs.showReadingRuler,
            onChanged: notifier.toggleReadingRuler,
          ),

          if (prefs.showReadingRuler) ...[
            Text('Ruler Height (${prefs.readingRulerHeight.round()}px)', style: theme.textTheme.labelMedium),
            Slider(
              value: prefs.readingRulerHeight,
              min: 20.0,
              max: 120.0,
              divisions: 10,
              onChanged: notifier.updateReadingRulerHeight,
            ),
            const SizedBox(height: UIConstants.spacingMd),
          ],

          // ── Text Highlight Option ──
          Text('Active Highlight Mode', style: theme.textTheme.labelMedium),
          const SizedBox(height: UIConstants.spacingXs),
          Row(
            children: HighlightMode.values.map((mode) {
              final isSelected = prefs.highlightMode == mode;
              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: ChoiceChip(
                    label: Text(mode.name, style: const TextStyle(fontSize: 12)),
                    selected: isSelected,
                    onSelected: (_) => notifier.updateHighlightMode(mode),
                  ),
                ),
              );
            }).toList(),
          ),

          const Divider(),

          // ── Speech Rate ──
          Text('Speech / Reading Speed (${prefs.readingSpeed.toStringAsFixed(1)}x)', style: theme.textTheme.labelMedium),
          Slider(
            value: prefs.readingSpeed,
            min: 0.5,
            max: 2.0,
            divisions: 15,
            onChanged: notifier.updateReadingSpeed,
          ),
          const SizedBox(height: UIConstants.spacingXl),
        ],
      ),
    );
  }
}
