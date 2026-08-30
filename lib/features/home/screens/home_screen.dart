import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/ui_constants.dart';
import '../../../core/database/app_database.dart';
import '../../../core/router/route_names.dart';
import '../../../core/theme/app_colors.dart';
import '../../reading/providers/reading_providers.dart';
import '../../reading/services/tts_service.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final TextEditingController _quickSpeakController = TextEditingController();
  bool _isSpeaking = false;

  final List<String> _quickPhrases = [
    'Hello, how are you?',
    'I am hard of hearing, please write here.',
    'Thank you so much!',
    'Could you please repeat that slowly?',
    'Where is the nearest help desk?',
  ];

  @override
  void dispose() {
    _quickSpeakController.dispose();
    super.dispose();
  }

  String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good Morning';
    if (hour < 17) return 'Good Afternoon';
    return 'Good Evening';
  }

  Future<void> _speakText(String text) async {
    if (text.trim().isEmpty) return;
    setState(() => _isSpeaking = true);
    final tts = ref.read(ttsServiceProvider);
    await tts.speak(text.trim());
    if (mounted) {
      setState(() => _isSpeaking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final db = ref.watch(appDatabaseProvider);

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _getGreeting(),
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              'Beyond Words Accessibility Hub',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        toolbarHeight: 68,
        actions: [
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            tooltip: 'Settings',
            onPressed: () => context.pushNamed(RouteNames.settings),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          // ── Status Banner ──
          _buildStatusBanner(theme),
          const SizedBox(height: 16),

          // ── Quick Communicator (Text to Speech Scratchpad) ──
          _buildQuickCommunicator(theme),
          const SizedBox(height: 20),

          // ── Assistant Overview & Highlights ──
          _buildFeatureHighlights(context, theme),
          const SizedBox(height: 20),

          // ── Recent Activity Feed ──
          _buildRecentActivitySection(context, theme, db),
          const SizedBox(height: 16),

          // ── Accessibility Tips Card ──
          _buildTipCard(theme),
        ],
      ),
    );
  }

  Widget _buildStatusBanner(ThemeData theme) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: theme.colorScheme.primaryContainer.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: theme.colorScheme.primary.withValues(alpha: 0.2),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: const BoxDecoration(
              color: Colors.green,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'AI Engine Active • Speech & Malayalam Translation Ready',
              style: theme.textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w600,
                color: theme.colorScheme.onPrimaryContainer,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Quick Communicator Box: For non-verbal or rapid text-to-speech communication.
  Widget _buildQuickCommunicator(ThemeData theme) {
    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
        border: Border.all(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.6),
        ),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: AppColors.readingModule.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.record_voice_over_rounded,
                  color: AppColors.readingModule,
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Quick Communicator (Text-to-Speech)',
                      style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    Text(
                      'Type or select a phrase to speak out loud',
                      style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Preset Chips
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: _quickPhrases.map((phrase) {
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ActionChip(
                    label: Text(phrase, style: const TextStyle(fontSize: 12)),
                    backgroundColor: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
                    onPressed: () {
                      _quickSpeakController.text = phrase;
                      _speakText(phrase);
                    },
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 10),

          // Input Text Field
          TextField(
            controller: _quickSpeakController,
            maxLines: 2,
            decoration: InputDecoration(
              hintText: 'Type any message to speak aloud...',
              hintStyle: TextStyle(color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.6)),
              filled: true,
              fillColor: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
              contentPadding: const EdgeInsets.all(12),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: 10),

          // Action Buttons
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              if (_quickSpeakController.text.isNotEmpty)
                TextButton.icon(
                  onPressed: () {
                    setState(() {
                      _quickSpeakController.clear();
                    });
                  },
                  icon: const Icon(Icons.clear_rounded, size: 16),
                  label: const Text('Clear'),
                ),
              TextButton.icon(
                onPressed: () {
                  if (_quickSpeakController.text.trim().isNotEmpty) {
                    Clipboard.setData(ClipboardData(text: _quickSpeakController.text.trim()));
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Copied to clipboard')),
                    );
                  }
                },
                icon: const Icon(Icons.copy_rounded, size: 16),
                label: const Text('Copy'),
              ),
              const SizedBox(width: 6),
              ElevatedButton.icon(
                onPressed: _isSpeaking
                    ? null
                    : () => _speakText(_quickSpeakController.text),
                icon: Icon(
                  _isSpeaking ? Icons.volume_up_rounded : Icons.campaign_rounded,
                  size: 18,
                ),
                label: Text(_isSpeaking ? 'Speaking...' : 'Speak Aloud'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.readingModule,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Feature highlights showing real status and quick launch.
  Widget _buildFeatureHighlights(BuildContext context, ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'ACCESSIBILITY TOOLS',
          style: theme.textTheme.labelMedium?.copyWith(
            fontWeight: FontWeight.bold,
            letterSpacing: 1.0,
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            // Speech & Live Translation Card
            Expanded(
              child: _buildToolCard(
                theme: theme,
                title: 'Live Speech',
                subtitle: 'Malayalam ⇄ English continuous dictation & translation',
                icon: Icons.mic_rounded,
                accentColor: AppColors.speechModule,
                lightColor: AppColors.speechModuleLight,
                onTap: () => context.goNamed(RouteNames.speech),
              ),
            ),
            const SizedBox(width: 12),
            // Sound Awareness Card
            Expanded(
              child: _buildToolCard(
                theme: theme,
                title: 'Sound Alerts',
                subtitle: 'Real-time detection for alarms, doorbells & sirens',
                icon: Icons.hearing_rounded,
                accentColor: AppColors.soundModule,
                lightColor: AppColors.soundModuleLight,
                onTap: () => context.goNamed(RouteNames.sound),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            // Reading & OCR Card
            Expanded(
              child: _buildToolCard(
                theme: theme,
                title: 'OCR & Reader',
                subtitle: 'Camera scan text with Dyslexia fonts & TTS reading',
                icon: Icons.document_scanner_rounded,
                accentColor: AppColors.readingModule,
                lightColor: AppColors.readingModuleLight,
                onTap: () => context.goNamed(RouteNames.reading),
              ),
            ),
            const SizedBox(width: 12),
            // AI Assistant Card
            Expanded(
              child: _buildToolCard(
                theme: theme,
                title: 'AI Assistant',
                subtitle: 'Summarize, explain & chat with Llama 3.2 Vision',
                icon: Icons.smart_toy_rounded,
                accentColor: AppColors.aiModule,
                lightColor: AppColors.aiModuleLight,
                onTap: () => context.goNamed(RouteNames.ai),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildToolCard({
    required ThemeData theme,
    required String title,
    required String subtitle,
    required IconData icon,
    required Color accentColor,
    required Color lightColor,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 18,
                  backgroundColor: lightColor,
                  child: Icon(icon, color: accentColor, size: 18),
                ),
                const Spacer(),
                Icon(
                  Icons.arrow_forward_rounded,
                  size: 16,
                  color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.5),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              title,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(
                fontSize: 11,
                color: theme.colorScheme.onSurfaceVariant,
                height: 1.25,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Recent Captions & Documents Activity Feed from Local Database
  Widget _buildRecentActivitySection(BuildContext context, ThemeData theme, AppDatabase db) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'RECENT CAPTIONS & ACTIVITY',
              style: theme.textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.bold,
                letterSpacing: 1.0,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            TextButton(
              onPressed: () => context.goNamed(RouteNames.speech),
              child: const Text('View All', style: TextStyle(fontSize: 12)),
            ),
          ],
        ),
        StreamBuilder<List<CaptionEntry>>(
          stream: db.watchAllCaptions(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: Padding(padding: EdgeInsets.all(8), child: CircularProgressIndicator()));
            }

            final items = snapshot.data ?? [];
            if (items.isEmpty) {
              return Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Center(
                  child: Text(
                    'No captions saved yet. Start captioning in the Speech Assistant!',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              );
            }

            final recentItems = items.take(2).toList();
            return Column(
              children: recentItems.map((item) {
                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  elevation: 0,
                  color: theme.colorScheme.surface,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                    side: BorderSide(color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5)),
                  ),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                    leading: const CircleAvatar(
                      backgroundColor: AppColors.speechModuleLight,
                      child: Icon(Icons.closed_caption_rounded, color: AppColors.speechModule, size: 20),
                    ),
                    title: Text(
                      item.originalText,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                    ),
                    subtitle: item.translatedText != null
                      ? Text(
                          '➔ ${item.translatedText}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            color: theme.colorScheme.secondary,
                            fontWeight: FontWeight.w500,
                          ),
                        )
                      : null,
                    trailing: IconButton(
                      icon: const Icon(Icons.volume_up_rounded, size: 20),
                      tooltip: 'Speak translation',
                      onPressed: () {
                        final textToSpeak = item.translatedText ?? item.originalText;
                        _speakText(textToSpeak);
                      },
                    ),
                    onTap: () => context.goNamed(RouteNames.speech),
                  ),
                );
              }).toList(),
            );
          },
        ),
      ],
    );
  }

  Widget _buildTipCard(ThemeData theme) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme.colorScheme.secondaryContainer.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: theme.colorScheme.secondary.withValues(alpha: 0.2),
        ),
      ),
      child: Row(
        children: [
          Icon(
            Icons.lightbulb_outline_rounded,
            color: theme.colorScheme.secondary,
            size: 24,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Tip: You can swap Malayalam & English speech translation instantly using the ⇄ button in Speech Assistant.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurface,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
