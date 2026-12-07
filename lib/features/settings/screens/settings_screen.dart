import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/languages.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/services/notification_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/color_schemes.dart';
import '../../../shared/widgets/ui_kit.dart';
import '../../ai/services/ai_service.dart';
import '../../ai/services/gemini_provider.dart';
import '../../sound/engine/sound_categories.dart';
import '../../sound/services/sound_monitor.dart';
import '../providers/settings_providers.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(settingsProvider);
    final n = ref.read(settingsProvider.notifier);
    final t = Theme.of(context);
    final cs = t.colorScheme;

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          const SliverAppBar.large(title: Text('Settings')),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 48),
            sliver: SliverList.list(
              children: [
                // ── Appearance ──
                const _Header(Icons.palette_rounded, 'Appearance'),
                SurfaceCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Theme', style: t.textTheme.labelLarge),
                      const SizedBox(height: 10),
                      GridView.count(
                        crossAxisCount: 3,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        mainAxisSpacing: 10,
                        crossAxisSpacing: 10,
                        childAspectRatio: 0.95,
                        children: AppThemeMode.values
                            .map((m) => _ThemeTile(
                                  mode: m,
                                  accent: s.accent,
                                  selected: s.themeMode == m,
                                  onTap: () => n.setThemeMode(m),
                                ))
                            .toList(),
                      ),
                      const SizedBox(height: 18),
                      Text('Accent colour', style: t.textTheme.labelLarge),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        children: [
                          for (var i = 0; i < AppColorSchemes.accents.length; i++)
                            Tooltip(
                              message: AppColorSchemes.accents[i].name,
                              child: InkWell(
                                customBorder: const CircleBorder(),
                                onTap: () => n.setAccent(i),
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 200),
                                  width: 42,
                                  height: 42,
                                  decoration: BoxDecoration(
                                    color: AppColorSchemes.accents[i].color,
                                    // Monochrome shows as a half-black, half-white circle.
                                    gradient: i == AppColorSchemes.monoIndex
                                        ? const LinearGradient(
                                            colors: [Colors.black, Colors.black, Colors.white, Colors.white],
                                            stops: [0, 0.5, 0.5, 1],
                                          )
                                        : null,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: s.accent == i ? cs.onSurface : cs.outlineVariant,
                                      width: 3,
                                    ),
                                  ),
                                  child: s.accent == i
                                      ? Icon(
                                          Icons.check_rounded,
                                          color: i == AppColorSchemes.monoIndex
                                              ? const Color(0xFF888888)
                                              : Colors.white,
                                        )
                                      : null,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      Row(
                        children: [
                          Text('Text size', style: t.textTheme.labelLarge),
                          const Spacer(),
                          Text('${(s.fontScale * 100).round()}%', style: t.textTheme.labelMedium),
                        ],
                      ),
                      Slider(
                        value: s.fontScale.clamp(0.8, 1.8),
                        min: 0.8,
                        max: 1.8,
                        divisions: 10,
                        onChanged: n.setFontScale,
                      ),
                      _Switch('Dyslexia-friendly font', 'Use OpenDyslexic everywhere',
                          s.useDyslexicFont, n.setDyslexicFont),
                      _Switch('Reduce motion', 'Fewer animations', s.reduceMotion,
                          n.setReduceMotion),
                      _Switch('Haptic feedback', 'Vibrate lightly on taps', s.haptics,
                          n.setHaptics),
                    ],
                  ),
                ),

                // ── Live translate ──
                const _Header(Icons.closed_caption_rounded, 'Live Translate'),
                SurfaceCard(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Column(
                    children: [
                      ListTile(
                        leading: const Icon(Icons.mic_rounded),
                        title: const Text('They speak'),
                        subtitle: Text(AppLanguages.byCode(s.speechSource).name),
                        onTap: () async {
                          final c = await showLanguagePicker(context,
                              selected: s.speechSource, title: 'Spoken language');
                          if (c != null) n.setSpeechLanguages(source: c);
                        },
                      ),
                      ListTile(
                        leading: const Icon(Icons.translate_rounded),
                        title: const Text('Translate into'),
                        subtitle: Text(AppLanguages.byCode(s.speechTarget).name),
                        onTap: () async {
                          final c = await showLanguagePicker(context,
                              selected: s.speechTarget, title: 'Translate into');
                          if (c != null) n.setSpeechLanguages(target: c);
                        },
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Row(
                          children: [
                            Text('Caption size', style: t.textTheme.labelLarge),
                            const Spacer(),
                            Text('${s.captionFontSize.round()}', style: t.textTheme.labelMedium),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: Slider(
                          value: s.captionFontSize.clamp(16, 48),
                          min: 16,
                          max: 48,
                          divisions: 16,
                          onChanged: n.setCaptionFontSize,
                        ),
                      ),
                      _Switch('Live translation', 'Translate each line as it is heard',
                          s.liveTranslation, n.setLiveTranslation, inset: true),
                      _Switch('Speak translations', 'Read each finished line aloud',
                          s.speakTranslations, n.setSpeakTranslations, inset: true),
                      _Switch('Keep screen on', 'While captions are running', s.keepScreenOn,
                          n.setKeepScreenOn, inset: true),
                      _Switch('Save transcripts', 'Keep a history of conversations',
                          s.autoSaveTranscripts, n.setAutoSaveTranscripts, inset: true),
                    ],
                  ),
                ),

                // ── Sound ──
                const _Header(Icons.hearing_rounded, 'Sound Awareness'),
                const _SoundSection(),

                // ── AI ──
                const _Header(Icons.auto_awesome_rounded, 'AI Assistant'),
                const _AiSection(),

                // ── Data ──
                const _Header(Icons.storage_rounded, 'Your data'),
                SurfaceCard(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Column(
                    children: [
                      _ClearTile('Clear transcripts', Icons.subtitles_off_rounded,
                          (ref) => ref.read(appDatabaseProvider).clearCaptions()),
                      _ClearTile('Clear sound history', Icons.notifications_off_rounded,
                          (ref) => ref.read(appDatabaseProvider).clearDetectedSounds()),
                      _ClearTile('Clear scanned documents', Icons.description_rounded,
                          (ref) => ref.read(appDatabaseProvider).clearOcrEntries()),
                      _ClearTile('Clear AI chats', Icons.chat_bubble_outline_rounded,
                          (ref) => ref.read(appDatabaseProvider).clearAllChats()),
                      ListTile(
                        leading: Icon(Icons.restart_alt_rounded, color: cs.error),
                        title: Text('Reset all settings', style: TextStyle(color: cs.error)),
                        subtitle: const Text('API keys are kept'),
                        onTap: () async {
                          final ok = await _confirm(context, 'Reset all settings?',
                              'Theme, language and sound preferences return to defaults.');
                          if (ok) {
                            await n.resetToDefaults();
                            if (context.mounted) showAppSnack(context, 'Settings reset');
                          }
                        },
                      ),
                    ],
                  ),
                ),

                const _Header(Icons.info_outline_rounded, 'About'),
                SurfaceCard(
                  child: Row(
                    children: [
                      IconBadge(icon: Icons.favorite_rounded, color: cs.primary, size: 48),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Beyond Words 1.0',
                                style: t.textTheme.titleMedium
                                    ?.copyWith(fontWeight: FontWeight.w700)),
                            Text(
                              'Accessibility companion for people who are deaf, hard of hearing '
                              'or have reading difficulties. Sound detection runs fully on-device.',
                              style: t.textTheme.bodySmall
                                  ?.copyWith(color: cs.onSurfaceVariant),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

Future<bool> _confirm(BuildContext context, String title, String body) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: Text(body),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Confirm')),
      ],
    ),
  );
  return r ?? false;
}

class _Header extends StatelessWidget {
  const _Header(this.icon, this.title);
  final IconData icon;
  final String title;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 26, 4, 10),
      child: Row(
        children: [
          Icon(icon, size: 20, color: cs.primary),
          const SizedBox(width: 8),
          Text(title,
              style: Theme.of(context)
                  .textTheme
                  .titleSmall
                  ?.copyWith(color: cs.primary, fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}

class _Switch extends StatelessWidget {
  const _Switch(this.title, this.subtitle, this.value, this.onChanged, {this.inset = false});
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;
  final bool inset;

  @override
  Widget build(BuildContext context) => SwitchListTile(
        contentPadding: inset ? null : EdgeInsets.zero,
        title: Text(title),
        subtitle: Text(subtitle),
        value: value,
        onChanged: (v) {
          HapticFeedback.selectionClick();
          onChanged(v);
        },
      );
}

class _ThemeTile extends StatelessWidget {
  const _ThemeTile({
    required this.mode,
    required this.accent,
    required this.selected,
    required this.onTap,
  });

  final AppThemeMode mode;
  final int accent;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final platform = MediaQuery.platformBrightnessOf(context);
    final scheme = AppTheme.schemeFor(AppTheme.resolve(mode, platform), accent);
    final cs = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: scheme.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? cs.primary : cs.outlineVariant,
            width: selected ? 3 : 1,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _dot(scheme.primary),
                _dot(scheme.secondaryContainer),
                _dot(scheme.onSurface),
              ],
            ),
            const SizedBox(height: 8),
            Icon(mode.icon, color: scheme.onSurface, size: 22),
            const SizedBox(height: 4),
            Text(
              mode.label,
              textAlign: TextAlign.center,
              maxLines: 2,
              style: TextStyle(
                color: scheme.onSurface,
                fontSize: 12,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _dot(Color c) => Container(
        width: 12,
        height: 12,
        margin: const EdgeInsets.symmetric(horizontal: 2),
        decoration: BoxDecoration(color: c, shape: BoxShape.circle),
      );
}

class _ClearTile extends ConsumerWidget {
  const _ClearTile(this.title, this.icon, this.action);
  final String title;
  final IconData icon;
  final Future<Object?> Function(WidgetRef) action;

  @override
  Widget build(BuildContext context, WidgetRef ref) => ListTile(
        leading: Icon(icon),
        title: Text(title),
        onTap: () async {
          final ok = await _confirm(context, '$title?', 'This cannot be undone.');
          if (!ok) return;
          await action(ref);
          if (context.mounted) showAppSnack(context, 'Done');
        },
      );
}

class _SoundSection extends ConsumerStatefulWidget {
  const _SoundSection();

  @override
  ConsumerState<_SoundSection> createState() => _SoundSectionState();
}

class _SoundSectionState extends ConsumerState<_SoundSection> {
  bool? _batteryOk;
  bool? _notifOk;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    final m = ref.read(soundMonitorProvider.notifier);
    final b = await m.isBatteryOptimizationIgnored;
    final nn = await NotificationService.instance.areEnabled();
    if (mounted) {
      setState(() {
        _batteryOk = b;
        _notifOk = nn;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(settingsProvider);
    final n = ref.read(settingsProvider.notifier);
    final t = Theme.of(context);
    final enabled = SoundCategories.all.where((c) => !s.soundDisabledCategories.contains(c.id));

    return SurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Sensitivity', style: t.textTheme.labelLarge),
          const SizedBox(height: 8),
          SegmentedButton<int>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(value: 0, label: Text('Low')),
              ButtonSegment(value: 1, label: Text('Balanced')),
              ButtonSegment(value: 2, label: Text('High')),
            ],
            selected: {s.soundSensitivity},
            onSelectionChanged: (v) => n.setSoundSensitivity(v.first),
          ),
          const SizedBox(height: 12),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Sounds to detect'),
            subtitle: Text('${enabled.length} of ${SoundCategories.all.length} enabled'),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => showModalBottomSheet<void>(
              context: context,
              isScrollControlled: true,
              builder: (_) => const _CategorySheet(),
            ),
          ),
          Row(
            children: [
              Text('Repeat alerts after', style: t.textTheme.labelLarge),
              const Spacer(),
              Text('${s.soundCooldownSec} s', style: t.textTheme.labelMedium),
            ],
          ),
          Slider(
            value: s.soundCooldownSec.toDouble().clamp(3, 60),
            min: 3,
            max: 60,
            divisions: 19,
            onChanged: (v) => n.setSoundCooldown(v.round()),
          ),
          _Switch('Notifications', 'Also shown on your smartwatch', s.soundNotify,
              n.setSoundNotify),
          _Switch('Vibrate', 'Distinct patterns per urgency', s.soundVibrate, n.setSoundVibrate),
          _Switch('Flash screen', 'Full-screen flash for urgent sounds', s.soundFlash,
              n.setSoundFlash),
          _Switch('Start when app opens', 'Resume listening automatically', s.soundAutoStart,
              n.setSoundAutoStart),
          const Divider(height: 24),
          _StatusRow(
            ok: _notifOk,
            title: 'Notification permission',
            fixLabel: 'Allow',
            onFix: () async {
              await NotificationService.instance.requestPermission();
              await _refresh();
            },
          ),
          _StatusRow(
            ok: _batteryOk,
            title: 'Unrestricted battery',
            fixLabel: 'Allow',
            onFix: () async {
              await ref.read(soundMonitorProvider.notifier).requestBatteryExemption();
              await _refresh();
            },
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            icon: const Icon(Icons.watch_rounded),
            label: const Text('Send test alert to phone & watch'),
            onPressed: () async {
              await NotificationService.instance.showTestAlert();
              if (context.mounted) showAppSnack(context, 'Test alert sent');
            },
          ),
        ],
      ),
    );
  }
}

class _StatusRow extends StatelessWidget {
  const _StatusRow({
    required this.ok,
    required this.title,
    required this.fixLabel,
    required this.onFix,
  });
  final bool? ok;
  final String title;
  final String fixLabel;
  final VoidCallback onFix;

  @override
  Widget build(BuildContext context) {
    final good = ok ?? false;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(good ? Icons.check_circle_rounded : Icons.error_outline_rounded,
              color: good ? Colors.green : Theme.of(context).colorScheme.error),
          const SizedBox(width: 10),
          Expanded(child: Text(title)),
          if (ok != null && !good) TextButton(onPressed: onFix, child: Text(fixLabel)),
        ],
      ),
    );
  }
}

class _CategorySheet extends ConsumerWidget {
  const _CategorySheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(settingsProvider);
    final n = ref.read(settingsProvider.notifier);
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.75,
      maxChildSize: 0.95,
      builder: (ctx, scroll) => ListView(
        controller: scroll,
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
            child: Text('Sounds to detect', style: Theme.of(ctx).textTheme.titleLarge),
          ),
          for (final c in SoundCategories.all)
            SwitchListTile(
              secondary: Text(c.emoji, style: const TextStyle(fontSize: 26)),
              title: Text(c.name),
              subtitle: Text(c.description),
              value: !s.soundDisabledCategories.contains(c.id),
              onChanged: (v) => n.setSoundCategoryEnabled(c.id, v),
            ),
        ],
      ),
    );
  }
}

class _AiSection extends ConsumerStatefulWidget {
  const _AiSection();

  @override
  ConsumerState<_AiSection> createState() => _AiSectionState();
}

class _AiSectionState extends ConsumerState<_AiSection> {
  bool _testing = false;
  String? _testResult;
  bool _testOk = false;

  Future<void> _test() async {
    setState(() {
      _testing = true;
      _testResult = null;
    });
    final ai = ref.read(aiServiceProvider);
    final sw = Stopwatch()..start();
    final r = await ai.complete('Reply with just the word: OK', maxTokens: 20);
    sw.stop();
    if (!mounted) return;
    setState(() {
      _testing = false;
      r.when(
        success: (_) {
          _testOk = true;
          _testResult = 'Connected to ${ai.activeProviderName} · ${sw.elapsedMilliseconds} ms';
        },
        failure: (m, _) {
          _testOk = false;
          _testResult = m;
        },
      );
    });
  }

  Future<void> _editKey(String title, String current, Future<void> Function(String) save) async {
    final c = TextEditingController(text: current);
    final v = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: c,
          obscureText: true,
          autocorrect: false,
          enableSuggestions: false,
          decoration: const InputDecoration(hintText: 'Paste key'),
        ),
        actions: [
          if (current.isNotEmpty)
            TextButton(onPressed: () => Navigator.pop(ctx, ''), child: const Text('Remove')),
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, c.text.trim()), child: const Text('Save')),
        ],
      ),
    );
    if (v != null) await save(v);
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(settingsProvider);
    final n = ref.read(settingsProvider.notifier);
    final t = Theme.of(context);
    String mask(String k) => k.isEmpty ? 'Not set' : '••••••${k.substring(k.length - 4)}';

    return SurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Provider', style: t.textTheme.labelLarge),
          const SizedBox(height: 8),
          SegmentedButton<AiProviderType>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(
                  value: AiProviderType.nvidia,
                  label: Text('NVIDIA NIM'),
                  icon: Icon(Icons.memory_rounded)),
              ButtonSegment(
                  value: AiProviderType.gemini,
                  label: Text('Gemini'),
                  icon: Icon(Icons.auto_awesome_rounded)),
            ],
            selected: {s.aiProvider},
            onSelectionChanged: (v) => n.setAiProvider(v.first),
          ),
          const SizedBox(height: 4),
          Text(
            'The other provider is used automatically as a backup when it has a key.',
            style: t.textTheme.bodySmall?.copyWith(color: t.colorScheme.onSurfaceVariant),
          ),
          const SizedBox(height: 8),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.key_rounded),
            title: const Text('NVIDIA API key'),
            subtitle: Text(s.nvidiaKey.length > 4 ? mask(s.nvidiaKey) : 'Using built-in key'),
            onTap: () => _editKey('NVIDIA API key', s.nvidiaKey, n.setNvidiaKey),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.key_rounded),
            title: const Text('Gemini API key'),
            subtitle: Text(s.geminiKey.length > 4 ? mask(s.geminiKey) : 'Not set — get one free at aistudio.google.com'),
            onTap: () => _editKey('Gemini API key', s.geminiKey, n.setGeminiKey),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.tune_rounded),
            title: const Text('Gemini model'),
            subtitle: Text(s.geminiModel),
            onTap: () async {
              final c = TextEditingController(text: s.geminiModel);
              final v = await showDialog<String>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('Gemini model'),
                  content: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TextField(controller: c, autocorrect: false),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: GeminiProvider.suggestedModels
                            .map((m) => ActionChip(
                                  label: Text(m),
                                  onPressed: () => Navigator.pop(ctx, m),
                                ))
                            .toList(),
                      ),
                    ],
                  ),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
                    FilledButton(
                        onPressed: () => Navigator.pop(ctx, c.text.trim()),
                        child: const Text('Save')),
                  ],
                ),
              );
              if (v != null && v.isNotEmpty) await n.setGeminiModel(v);
            },
          ),
          const SizedBox(height: 8),
          Text('Reply length', style: t.textTheme.labelLarge),
          const SizedBox(height: 8),
          SegmentedButton<AiReplyLength>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(value: AiReplyLength.short, label: Text('Short')),
              ButtonSegment(value: AiReplyLength.balanced, label: Text('Balanced')),
              ButtonSegment(value: AiReplyLength.detailed, label: Text('Detailed')),
            ],
            selected: {s.aiReplyLength},
            onSelectionChanged: (v) => n.setAiReplyLength(v.first),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Text('Creativity', style: t.textTheme.labelLarge),
              const Spacer(),
              Text(s.aiTemperature.toStringAsFixed(1), style: t.textTheme.labelMedium),
            ],
          ),
          Slider(
            value: s.aiTemperature.clamp(0, 1.2),
            min: 0,
            max: 1.2,
            divisions: 12,
            onChanged: n.setAiTemperature,
          ),
          FilledButton.tonalIcon(
            onPressed: _testing ? null : _test,
            icon: _testing
                ? const SizedBox(
                    width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.network_check_rounded),
            label: const Text('Test connection'),
          ),
          if (_testResult != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Row(
                children: [
                  Icon(_testOk ? Icons.check_circle_rounded : Icons.error_outline_rounded,
                      size: 18, color: _testOk ? Colors.green : t.colorScheme.error),
                  const SizedBox(width: 8),
                  Expanded(child: Text(_testResult!, style: t.textTheme.bodySmall)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
