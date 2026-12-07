import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/languages.dart';
import '../../../core/database/app_database.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/router/route_names.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/services/tts_service.dart';
import '../../../shared/widgets/ui_kit.dart';
import '../../sound/engine/sound_categories.dart';
import '../../sound/services/sound_monitor.dart';
import '../../speech/services/live_caption_controller.dart';
import '../../speech/services/translation_service.dart';

final _recentSoundsProvider = StreamProvider<List<DetectedSound>>(
  (ref) => ref.watch(appDatabaseProvider).watchRecentDetectedSounds(limit: 4),
);

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final _controller = TextEditingController();
  String _speakLang = 'en';
  bool _speaking = false;
  bool _translating = false;

  static const _phrases = [
    'I am hard of hearing. Please type or speak slowly.',
    'Could you please repeat that?',
    'Thank you!',
    'Please write it down for me.',
    'I need help.',
    'Where is the help desk?',
  ];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String get _greeting {
    final h = DateTime.now().hour;
    if (h < 12) return 'Good morning';
    if (h < 17) return 'Good afternoon';
    return 'Good evening';
  }

  Future<void> _speak(String text) async {
    final t = text.trim();
    if (t.isEmpty) return;
    HapticFeedback.lightImpact();
    setState(() => _speaking = true);
    var toSpeak = t;
    final detected = AppLanguages.detect(t).code;
    if (detected != _speakLang) {
      setState(() => _translating = true);
      final r = await ref
          .read(translationServiceProvider)
          .translate(text: t, sourceLang: detected, targetLang: _speakLang);
      toSpeak = r.getOrNull() ?? t;
      if (mounted) setState(() => _translating = false);
    }
    await ref.read(ttsServiceProvider).speak(toSpeak, langCode: _speakLang);
    if (mounted) setState(() => _speaking = false);
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final cs = t.colorScheme;
    final sound = ref.watch(soundMonitorProvider);
    final live = ref.watch(liveCaptionProvider);
    final recent = ref.watch(_recentSoundsProvider).valueOrNull ?? const [];

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 8, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _greeting,
                            style: t.textTheme.titleMedium?.copyWith(color: cs.onSurfaceVariant),
                          ),
                          Text(
                            'Beyond Words',
                            style: t.textTheme.headlineMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton.filledTonal(
                      tooltip: 'Settings',
                      onPressed: () => context.push(RouteNames.settingsPath),
                      icon: const Icon(Icons.settings_rounded),
                    ),
                  ],
                ),
              ),
            ),
            SliverPadding(
              padding: EdgeInsets.fromLTRB(16, 8, 16, 24 + MediaQuery.paddingOf(context).bottom),
              sliver: SliverList.list(
                children: [
                  _SoundHero(state: sound),
                  const SizedBox(height: 16),
                  IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: _FeatureTile(
                            icon: Icons.closed_caption_rounded,
                            color: const Color(0xFF3D7BFF),
                            title: 'Live Translate',
                            subtitle: live.isActive ? 'Listening now' : 'Captions + translation',
                            active: live.isActive,
                            onTap: () => context.go(RouteNames.speechPath),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _FeatureTile(
                            icon: Icons.chrome_reader_mode_rounded,
                            color: const Color(0xFF00A884),
                            title: 'Read',
                            subtitle: 'Scan & listen',
                            onTap: () => context.go(RouteNames.readingPath),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  _FeatureTile(
                    icon: Icons.auto_awesome_rounded,
                    color: const Color(0xFF8E5CF7),
                    title: 'AI Assistant',
                    subtitle: 'Ask anything, in any language',
                    wide: true,
                    onTap: () => context.go(RouteNames.aiPath),
                  ),
                  const SizedBox(height: 24),
                  SectionTitle(
                    'Speak for me',
                    action: FilledButton.tonalIcon(
                      icon: const Icon(Icons.record_voice_over_rounded, size: 18),
                      label: Text(AppLanguages.byCode(_speakLang).nativeName),
                      onPressed: () async {
                        final c = await showLanguagePicker(
                          context,
                          selected: _speakLang,
                          title: 'Speak in',
                        );
                        if (c != null) setState(() => _speakLang = c);
                      },
                    ),
                  ),
                  SurfaceCard(
                    padding: const EdgeInsets.fromLTRB(16, 8, 8, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _controller,
                                minLines: 1,
                                maxLines: 4,
                                textInputAction: TextInputAction.send,
                                onSubmitted: _speak,
                                decoration: const InputDecoration(
                                  hintText: 'Type a message to say out loud…',
                                  border: InputBorder.none,
                                  enabledBorder: InputBorder.none,
                                  focusedBorder: InputBorder.none,
                                  filled: false,
                                ),
                              ),
                            ),
                            IconButton.filled(
                              tooltip: 'Speak',
                              onPressed:
                                  _speaking
                                      ? () {
                                        ref.read(ttsServiceProvider).stop();
                                        setState(() => _speaking = false);
                                      }
                                      : () => _speak(_controller.text),
                              icon:
                                  _translating
                                      ? const SizedBox(
                                        width: 20,
                                        height: 20,
                                        child: CircularProgressIndicator(strokeWidth: 2.5),
                                      )
                                      : Icon(
                                        _speaking ? Icons.stop_rounded : Icons.volume_up_rounded,
                                      ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children:
                              _phrases
                                  .map(
                                    (p) => ActionChip(
                                      label: Text(p),
                                      onPressed: () {
                                        _controller.text = p;
                                        _speak(p);
                                      },
                                    ),
                                  )
                                  .toList(),
                        ),
                        if (_speakLang != 'en')
                          Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Text(
                              'English text is translated to ${AppLanguages.nameOf(_speakLang)} before speaking.',
                              style: t.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  SectionTitle(
                    'Recent sounds',
                    action: TextButton(
                      onPressed: () => context.go(RouteNames.soundPath),
                      child: const Text('See all'),
                    ),
                  ),
                  if (recent.isEmpty)
                    SurfaceCard(
                      child: Row(
                        children: [
                          Icon(Icons.hearing_rounded, color: cs.onSurfaceVariant),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'No alerts yet. Turn on Sound Awareness to be notified of '
                              'doorbells, alarms, babies crying and more.',
                              style: t.textTheme.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    SurfaceCard(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Column(
                        children:
                            recent.map((s) {
                              final cat =
                                  s.categoryIndex >= 0 &&
                                          s.categoryIndex < SoundCategories.all.length
                                      ? SoundCategories.all[s.categoryIndex]
                                      : null;
                              return ListTile(
                                leading: Text(
                                  cat?.emoji ?? '🔔',
                                  style: const TextStyle(fontSize: 26),
                                ),
                                title: Text(cat?.name ?? s.label),
                                subtitle: Text(s.label),
                                trailing: Text(
                                  _ago(s.detectedAt),
                                  style: t.textTheme.labelMedium?.copyWith(
                                    color: cs.onSurfaceVariant,
                                  ),
                                ),
                              );
                            }).toList(),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  static String _ago(DateTime d) {
    final diff = DateTime.now().difference(d);
    if (diff.inSeconds < 60) return 'now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  }
}

class _SoundHero extends ConsumerWidget {
  const _SoundHero({required this.state});
  final SoundMonitorState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context);
    final cs = t.colorScheme;
    final on = state.isActive;
    final paused = state.status == SoundMonitorStatus.paused;
    final bg = on ? cs.primary : cs.surfaceContainerHigh;
    final fg = on ? cs.onPrimary : cs.onSurface;

    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(28),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.go(RouteNames.soundPath),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.hearing_rounded, color: fg, size: 22),
                        const SizedBox(width: 8),
                        Text(
                          'Sound Awareness',
                          style: t.textTheme.titleMedium?.copyWith(
                            color: fg,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      !on
                          ? 'Off — tap to protect yourself'
                          : paused
                          ? 'Paused while Live Translate listens'
                          : state.alertCount == 0
                          ? 'Listening in the background'
                          : '${state.alertCount} alert${state.alertCount == 1 ? '' : 's'} this session',
                      style: t.textTheme.bodyLarge?.copyWith(color: fg.withValues(alpha: 0.9)),
                    ),
                    if (on && state.topSounds.isNotEmpty && !paused) ...[
                      const SizedBox(height: 6),
                      Text(
                        'Hearing: ${state.topSounds.first.key}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: t.textTheme.bodySmall?.copyWith(color: fg.withValues(alpha: 0.8)),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Switch(
                value: on,
                onChanged: (v) async {
                  HapticFeedback.mediumImpact();
                  final m = ref.read(soundMonitorProvider.notifier);
                  if (!v) {
                    await m.stop();
                    return;
                  }
                  final r = await m.start();
                  if (!context.mounted) return;
                  if (r == StartResult.micDenied) {
                    showAppSnack(context, 'Microphone permission is needed.');
                  } else if (r == StartResult.failed) {
                    showAppSnack(context, 'Could not start sound awareness.');
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FeatureTile extends StatelessWidget {
  const _FeatureTile({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.active = false,
    this.wide = false,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool active;
  final bool wide;

  static Widget _wrap(bool wide, Widget child) => wide ? Expanded(child: child) : child;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final content = [
      IconBadge(icon: icon, color: color, size: 48),
      SizedBox(width: wide ? 14 : 0, height: wide ? 0 : 14),
      _wrap(
        wide,
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(title, style: t.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 2),
            Text(
              subtitle,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: t.textTheme.bodySmall?.copyWith(color: t.colorScheme.onSurfaceVariant),
            ),
          ],
        ),
      ),
      if (wide) Icon(Icons.chevron_right_rounded, color: t.colorScheme.onSurfaceVariant),
    ];
    return SurfaceCard(
      onTap: onTap,
      borderColor: active ? AppColors.feature(context, color) : null,
      child:
          wide
              ? Row(children: content)
              : Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: content,
              ),
    );
  }
}
