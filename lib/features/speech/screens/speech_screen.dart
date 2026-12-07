import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/languages.dart';
import '../../../core/database/app_database.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/router/route_names.dart';
import '../../../shared/widgets/ui_kit.dart';
import '../../settings/providers/settings_providers.dart';
import '../services/live_caption_controller.dart';

class SpeechScreen extends ConsumerStatefulWidget {
  const SpeechScreen({super.key});

  @override
  ConsumerState<SpeechScreen> createState() => _SpeechScreenState();
}

class _SpeechScreenState extends ConsumerState<SpeechScreen> {
  bool _flipTranslation = false;
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    // Refresh the elapsed-time label once a second while live.
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && ref.read(liveCaptionProvider).isActive) setState(() {});
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final settings = ref.watch(settingsProvider);
    final live = ref.watch(liveCaptionProvider);
    final ctrl = ref.read(liveCaptionProvider.notifier);
    final source = AppLanguages.byCode(settings.speechSource);
    final target = AppLanguages.byCode(settings.speechTarget);

    ref.listen<LiveCaptionState>(liveCaptionProvider, (prev, next) {
      if (next.status == LiveStatus.error &&
          prev?.status != LiveStatus.error &&
          next.error != null) {
        showAppSnack(context, next.error!, icon: Icons.error_outline_rounded);
      }
    });

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 20,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Live Translate'),
            Text(
              _statusText(live),
              style: t.textTheme.bodySmall?.copyWith(color: t.colorScheme.onSurfaceVariant),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Caption size',
            icon: const Icon(Icons.format_size_rounded),
            onPressed: () => _showSizeSheet(context),
          ),
          IconButton(
            tooltip: 'History',
            icon: const Icon(Icons.history_rounded),
            onPressed: () => _showHistory(context),
          ),
          PopupMenuButton<String>(
            tooltip: 'More',
            onSelected: (v) => _onMenu(v, live),
            itemBuilder:
                (_) => [
                  PopupMenuItem(
                    value: 'flip',
                    child: ListTile(
                      leading: const Icon(Icons.screen_rotation_alt_rounded),
                      title: Text(_flipTranslation ? 'Unflip translation' : 'Face-to-face mode'),
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'copy',
                    child: ListTile(
                      leading: Icon(Icons.copy_all_rounded),
                      title: Text('Copy conversation'),
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'save',
                    child: ListTile(
                      leading: Icon(Icons.bookmark_add_outlined),
                      title: Text('Save to history'),
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'clear',
                    child: ListTile(
                      leading: Icon(Icons.delete_sweep_outlined),
                      title: Text('Clear screen'),
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'settings',
                    child: ListTile(
                      leading: Icon(Icons.settings_outlined),
                      title: Text('Settings'),
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                ],
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            _LanguageBar(
              source: source,
              target: target,
              onSource: () async {
                final code = await showLanguagePicker(
                  context,
                  selected: source.code,
                  title: 'Speaker\'s language',
                );
                if (code == null) return;
                final n = ref.read(settingsProvider.notifier);
                await n.setSpeechLanguages(
                  source: code,
                  target: code == target.code ? source.code : null,
                );
              },
              onTarget: () async {
                final code = await showLanguagePicker(
                  context,
                  selected: target.code,
                  title: 'Translate into',
                );
                if (code == null) return;
                final n = ref.read(settingsProvider.notifier);
                await n.setSpeechLanguages(
                  target: code,
                  source: code == source.code ? target.code : null,
                );
              },
              onSwap:
                  () => ref
                      .read(settingsProvider.notifier)
                      .setSpeechLanguages(source: target.code, target: source.code),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 4, 12, 0),
                child: Column(
                  children: [
                    Expanded(
                      flex: 4,
                      child: _CaptionPane(
                        title: source.name,
                        subtitle: 'Heard',
                        icon: Icons.record_voice_over_rounded,
                        segments: live.segments,
                        showTranslation: false,
                        fontSize: settings.captionFontSize * 0.82,
                        live: live.isActive,
                        emptyText:
                            live.isActive
                                ? 'Listening… speak in ${source.name}'
                                : 'Tap the microphone and let the other person speak in ${source.name}.',
                        onLineAction: (seg) => _lineActions(seg, isTranslationPane: false),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Expanded(
                      flex: 5,
                      child: RotatedBox(
                        quarterTurns: _flipTranslation ? 2 : 0,
                        child: _CaptionPane(
                          title: target.name,
                          subtitle: 'Translation',
                          icon: Icons.translate_rounded,
                          segments: live.segments,
                          showTranslation: true,
                          emphasized: true,
                          fontSize: settings.captionFontSize,
                          live: live.isActive,
                          emptyText:
                              'Translation in ${target.name} appears here instantly, line by line.',
                          onLineAction: (seg) => _lineActions(seg, isTranslationPane: true),
                          onRetry: ctrl.retry,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            _ControlBar(
              live: live,
              elapsed:
                  live.startedAt == null || !live.isActive
                      ? null
                      : DateTime.now().difference(live.startedAt!),
              onMic: () {
                if (settings.haptics) HapticFeedback.mediumImpact();
                ctrl.toggle();
              },
              onReply: () => _showReplySheet(context, target, source),
              onSave: () async {
                final ok = await ctrl.saveTranscript();
                if (context.mounted) {
                  showAppSnack(
                    context,
                    ok ? 'Saved to history' : 'Nothing to save yet',
                    icon: ok ? Icons.check_circle_rounded : Icons.info_outline,
                  );
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  String _statusText(LiveCaptionState s) => switch (s.status) {
    LiveStatus.idle => s.hasContent ? 'Stopped' : 'Ready',
    LiveStatus.starting => 'Starting microphone…',
    LiveStatus.listening => 'Listening live',
    LiveStatus.reconnecting => s.error ?? 'Reconnecting…',
    LiveStatus.speaking => 'Speaking your reply…',
    LiveStatus.error => 'Needs attention',
  };

  void _onMenu(String v, LiveCaptionState live) {
    final ctrl = ref.read(liveCaptionProvider.notifier);
    switch (v) {
      case 'flip':
        setState(() => _flipTranslation = !_flipTranslation);
      case 'copy':
        final text = live.segments.map((s) => '${s.source}\n→ ${s.translation}').join('\n\n');
        if (text.trim().isEmpty) {
          showAppSnack(context, 'Nothing to copy yet');
          return;
        }
        Clipboard.setData(ClipboardData(text: text));
        showAppSnack(context, 'Conversation copied', icon: Icons.copy_rounded);
      case 'save':
        ctrl.saveTranscript().then((ok) {
          if (mounted) showAppSnack(context, ok ? 'Saved to history' : 'Nothing to save yet');
        });
      case 'clear':
        ctrl.clear();
      case 'settings':
        context.pushNamed(RouteNames.settings);
    }
  }

  void _lineActions(CaptionSegment seg, {required bool isTranslationPane}) {
    final settings = ref.read(settingsProvider);
    final ctrl = ref.read(liveCaptionProvider.notifier);
    final text =
        isTranslationPane
            ? (seg.isReply ? seg.source : seg.translation)
            : (seg.isReply ? seg.translation : seg.source);
    final lang = isTranslationPane ? settings.speechTarget : settings.speechSource;
    if (text.trim().isEmpty) return;
    HapticFeedback.selectionClick();
    showModalBottomSheet<void>(
      context: context,
      builder:
          (ctx) => SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 12),
                  child: Text(text, style: Theme.of(ctx).textTheme.titleMedium),
                ),
                ListTile(
                  leading: const Icon(Icons.volume_up_rounded),
                  title: const Text('Read aloud'),
                  onTap: () {
                    Navigator.pop(ctx);
                    ctrl.speak(text, lang);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.copy_rounded),
                  title: const Text('Copy'),
                  onTap: () {
                    Clipboard.setData(ClipboardData(text: text));
                    Navigator.pop(ctx);
                    showAppSnack(context, 'Copied');
                  },
                ),
                if (!seg.isReply)
                  ListTile(
                    leading: const Icon(Icons.refresh_rounded),
                    title: const Text('Translate again'),
                    onTap: () {
                      Navigator.pop(ctx);
                      ctrl.retry(seg.id);
                    },
                  ),
                const SizedBox(height: 8),
              ],
            ),
          ),
    );
  }

  void _showSizeSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      builder:
          (ctx) => Consumer(
            builder: (ctx, ref, _) {
              final s = ref.watch(settingsProvider);
              final n = ref.read(settingsProvider.notifier);
              return SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Caption size', style: Theme.of(ctx).textTheme.titleLarge),
                      const SizedBox(height: 8),
                      Text(
                        'Aa  ${s.captionFontSize.round()}',
                        style: TextStyle(fontSize: s.captionFontSize, fontWeight: FontWeight.w600),
                      ),
                      Slider(
                        value: s.captionFontSize,
                        min: 16,
                        max: 44,
                        divisions: 14,
                        label: s.captionFontSize.round().toString(),
                        onChanged: n.setCaptionFontSize,
                      ),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Translate while speaking'),
                        subtitle: const Text('Show the translation before the sentence ends'),
                        value: s.liveTranslation,
                        onChanged: n.setLiveTranslation,
                      ),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Keep screen on'),
                        value: s.keepScreenOn,
                        onChanged: n.setKeepScreenOn,
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
    );
  }

  void _showReplySheet(BuildContext context, AppLanguage mine, AppLanguage theirs) {
    final controller = TextEditingController();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder:
          (ctx) => Padding(
            padding: EdgeInsets.fromLTRB(20, 0, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Type your reply', style: Theme.of(ctx).textTheme.titleLarge),
                const SizedBox(height: 4),
                Text(
                  'Write in ${mine.name}. It will be translated to ${theirs.name}'
                  '${ref.read(settingsProvider).speakTranslations ? ' and spoken aloud' : ''}.',
                  style: Theme.of(ctx).textTheme.bodySmall,
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: controller,
                  autofocus: true,
                  minLines: 1,
                  maxLines: 4,
                  textInputAction: TextInputAction.send,
                  decoration: InputDecoration(hintText: 'Your message in ${mine.name}…'),
                  onSubmitted: (v) {
                    Navigator.pop(ctx);
                    ref.read(liveCaptionProvider.notifier).sendReply(v);
                  },
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: Consumer(
                        builder:
                            (ctx, ref, _) => SwitchListTile(
                              contentPadding: EdgeInsets.zero,
                              dense: true,
                              title: const Text('Speak aloud'),
                              value: ref.watch(settingsProvider).speakTranslations,
                              onChanged: ref.read(settingsProvider.notifier).setSpeakTranslations,
                            ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    FilledButton.icon(
                      icon: const Icon(Icons.send_rounded),
                      label: const Text('Send'),
                      onPressed: () {
                        Navigator.pop(ctx);
                        ref.read(liveCaptionProvider.notifier).sendReply(controller.text);
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
    );
  }

  void _showHistory(BuildContext context) {
    final db = ref.read(appDatabaseProvider);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder:
          (ctx) => DraggableScrollableSheet(
            expand: false,
            initialChildSize: 0.7,
            maxChildSize: 0.95,
            builder:
                (ctx, scroll) => Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(24, 0, 12, 8),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Conversation history',
                              style: Theme.of(ctx).textTheme.titleLarge,
                            ),
                          ),
                          TextButton(
                            onPressed: () async {
                              final ok = await _confirm(ctx, 'Delete all saved conversations?');
                              if (ok) await db.clearCaptions();
                            },
                            child: const Text('Clear all'),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: StreamBuilder<List<CaptionEntry>>(
                        stream: db.watchAllCaptions(),
                        builder: (ctx, snap) {
                          final items = snap.data ?? const <CaptionEntry>[];
                          if (snap.connectionState == ConnectionState.waiting && items.isEmpty) {
                            return const Center(child: CircularProgressIndicator());
                          }
                          if (items.isEmpty) {
                            return const EmptyHint(
                              icon: Icons.forum_outlined,
                              title: 'No saved conversations',
                              message:
                                  'Conversations are saved automatically when you stop listening.',
                            );
                          }
                          return ListView.separated(
                            controller: scroll,
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                            itemCount: items.length,
                            separatorBuilder: (_, __) => const SizedBox(height: 8),
                            itemBuilder: (ctx, i) {
                              final e = items[i];
                              final from = AppLanguages.nameOf(e.sourceLanguage);
                              final to = AppLanguages.nameOf(e.targetLanguage ?? 'en');
                              return SurfaceCard(
                                padding: const EdgeInsets.fromLTRB(16, 12, 4, 12),
                                onTap: () {
                                  ref.read(liveCaptionProvider.notifier).loadFromHistory(e);
                                  Navigator.pop(ctx);
                                },
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            '$from → $to · ${_fmtDate(e.createdAt)}',
                                            style: Theme.of(ctx).textTheme.labelMedium?.copyWith(
                                              color: Theme.of(ctx).colorScheme.primary,
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            e.originalText,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                          if (e.translatedText != null)
                                            Text(
                                              e.translatedText!,
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                              style: Theme.of(ctx).textTheme.bodySmall?.copyWith(
                                                color: Theme.of(ctx).colorScheme.onSurfaceVariant,
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                    IconButton(
                                      tooltip: 'Delete',
                                      icon: const Icon(Icons.delete_outline_rounded),
                                      onPressed: () => db.deleteCaption(e.id),
                                    ),
                                  ],
                                ),
                              );
                            },
                          );
                        },
                      ),
                    ),
                  ],
                ),
          ),
    );
  }
}

String _fmtDate(DateTime d) {
  final now = DateTime.now();
  final hh = d.hour.toString().padLeft(2, '0');
  final mm = d.minute.toString().padLeft(2, '0');
  if (d.year == now.year && d.month == now.month && d.day == now.day) return 'Today $hh:$mm';
  return '${d.day}/${d.month} $hh:$mm';
}

Future<bool> _confirm(BuildContext context, String message) async {
  final r = await showDialog<bool>(
    context: context,
    builder:
        (ctx) => AlertDialog(
          content: Text(message),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete')),
          ],
        ),
  );
  return r ?? false;
}

class _LanguageBar extends StatelessWidget {
  const _LanguageBar({
    required this.source,
    required this.target,
    required this.onSource,
    required this.onTarget,
    required this.onSwap,
  });

  final AppLanguage source;
  final AppLanguage target;
  final VoidCallback onSource;
  final VoidCallback onTarget;
  final VoidCallback onSwap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    Widget chip(AppLanguage l, String hint, VoidCallback onTap) => Expanded(
      child: Material(
        color: cs.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  hint,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: cs.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        l.name,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                      ),
                    ),
                    const Icon(Icons.expand_more_rounded, size: 20),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
      child: Row(
        children: [
          chip(source, 'They speak', onSource),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: IconButton.filledTonal(
              tooltip: 'Swap languages',
              onPressed: onSwap,
              icon: const Icon(Icons.swap_horiz_rounded),
            ),
          ),
          chip(target, 'I read', onTarget),
        ],
      ),
    );
  }
}

class _CaptionPane extends StatelessWidget {
  const _CaptionPane({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.segments,
    required this.showTranslation,
    required this.fontSize,
    required this.live,
    required this.emptyText,
    required this.onLineAction,
    this.emphasized = false,
    this.onRetry,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final List<CaptionSegment> segments;
  final bool showTranslation;
  final double fontSize;
  final bool live;
  final String emptyText;
  final bool emphasized;
  final void Function(CaptionSegment) onLineAction;
  final void Function(int id)? onRetry;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final cs = t.colorScheme;
    final bg = emphasized ? cs.primaryContainer.withValues(alpha: 0.35) : cs.surfaceContainerLow;
    final accent = emphasized ? cs.primary : cs.onSurfaceVariant;

    return Container(
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color:
              emphasized
                  ? cs.primary.withValues(alpha: 0.35)
                  : cs.outlineVariant.withValues(alpha: 0.5),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 12, 4),
            child: Row(
              children: [
                Icon(icon, size: 16, color: accent),
                const SizedBox(width: 6),
                Text(
                  '${subtitle.toUpperCase()} · ${title.toUpperCase()}',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.8,
                    color: accent,
                  ),
                ),
                const Spacer(),
                if (live) const StatusPill(label: 'LIVE', color: Colors.red, pulsing: true),
              ],
            ),
          ),
          Expanded(
            child:
                segments.isEmpty
                    ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Text(
                          emptyText,
                          textAlign: TextAlign.center,
                          style: t.textTheme.bodyLarge?.copyWith(color: cs.onSurfaceVariant),
                        ),
                      ),
                    )
                    : ListView.builder(
                      // Reversed so the newest line is always visible at the bottom.
                      reverse: true,
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                      itemCount: segments.length,
                      itemBuilder: (context, i) {
                        final seg = segments[segments.length - 1 - i];
                        return _CaptionLine(
                          key: ValueKey('${showTranslation}_${seg.id}'),
                          segment: seg,
                          showTranslation: showTranslation,
                          isLatest: i == 0,
                          fontSize: fontSize,
                          onLongPress: () => onLineAction(seg),
                          onRetry: onRetry == null ? null : () => onRetry!(seg.id),
                        );
                      },
                    ),
          ),
        ],
      ),
    );
  }
}

class _CaptionLine extends StatelessWidget {
  const _CaptionLine({
    super.key,
    required this.segment,
    required this.showTranslation,
    required this.isLatest,
    required this.fontSize,
    required this.onLongPress,
    this.onRetry,
  });

  final CaptionSegment segment;
  final bool showTranslation;
  final bool isLatest;
  final double fontSize;
  final VoidCallback onLongPress;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final s = segment;
    // Replies are typed by the user: their own text sits in the translation
    // pane, the translated version in the speaker pane.
    final text =
        showTranslation
            ? (s.isReply ? s.source : s.translation)
            : (s.isReply ? s.translation : s.source);
    final pending = showTranslation && !s.isReply && s.translation.isEmpty;
    final dim = !isLatest;

    Widget body;
    if (pending && s.failed) {
      body = InkWell(
        onTap: onRetry,
        child: Row(
          children: [
            Icon(Icons.refresh_rounded, color: cs.error, size: 20),
            const SizedBox(width: 6),
            Text('Translation failed — tap to retry', style: TextStyle(color: cs.error)),
          ],
        ),
      );
    } else if (pending) {
      body = _TypingDots(color: cs.primary);
    } else {
      body = AnimatedDefaultTextStyle(
        duration: const Duration(milliseconds: 200),
        style: TextStyle(
          fontSize: isLatest ? fontSize : fontSize * 0.86,
          height: 1.35,
          fontWeight: isLatest ? FontWeight.w600 : FontWeight.w500,
          color: cs.onSurface.withValues(alpha: dim ? 0.62 : (s.isFinal ? 1 : 0.85)),
          fontFamily: Theme.of(context).textTheme.bodyLarge?.fontFamily,
        ),
        child: Text.rich(
          TextSpan(
            children: [
              TextSpan(text: text),
              if (!s.isFinal && !showTranslation)
                TextSpan(text: ' ▍', style: TextStyle(color: cs.primary)),
              if (showTranslation && s.translating && !s.isReply && isLatest)
                TextSpan(text: '  •', style: TextStyle(color: cs.primary)),
            ],
          ),
        ),
      );
    }

    return GestureDetector(
      onLongPress: onLongPress,
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (s.isReply)
              Padding(
                padding: const EdgeInsets.only(bottom: 2),
                child: Text(
                  showTranslation ? 'YOU' : 'YOUR REPLY',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.8,
                    color: cs.tertiary,
                  ),
                ),
              ),
            body,
          ],
        ),
      ),
    );
  }
}

class _TypingDots extends StatefulWidget {
  const _TypingDots({required this.color});
  final Color color;

  @override
  State<_TypingDots> createState() => _TypingDotsState();
}

class _TypingDotsState extends State<_TypingDots> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1000),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 24,
      child: AnimatedBuilder(
        animation: _c,
        builder:
            (_, __) => Row(
              mainAxisSize: MainAxisSize.min,
              children: List.generate(3, (i) {
                final phase = ((_c.value * 3) - i).clamp(0.0, 1.0);
                final o = 0.3 + 0.7 * (1 - (phase - 0.5).abs() * 2).clamp(0.0, 1.0);
                return Container(
                  margin: const EdgeInsets.only(right: 5),
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: widget.color.withValues(alpha: o),
                    shape: BoxShape.circle,
                  ),
                );
              }),
            ),
      ),
    );
  }
}

class _ControlBar extends StatelessWidget {
  const _ControlBar({
    required this.live,
    required this.elapsed,
    required this.onMic,
    required this.onReply,
    required this.onSave,
  });

  final LiveCaptionState live;
  final Duration? elapsed;
  final VoidCallback onMic;
  final VoidCallback onReply;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final active = live.isActive;
    final starting = live.status == LiveStatus.starting;
    final micColor = active ? Colors.red.shade600 : cs.primary;
    final e = elapsed;
    final time =
        e == null
            ? null
            : '${e.inMinutes.toString().padLeft(2, '0')}:${(e.inSeconds % 60).toString().padLeft(2, '0')}';

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 12),
      child: Row(
        children: [
          _SideButton(icon: Icons.keyboard_rounded, label: 'Reply', onTap: onReply),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Semantics(
                  button: true,
                  label: active ? 'Stop live captions' : 'Start live captions',
                  child: GestureDetector(
                    onTap: starting ? null : onMic,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 120),
                      width: 76,
                      height: 76,
                      decoration: BoxDecoration(
                        color: micColor,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: micColor.withValues(alpha: 0.35),
                            blurRadius: active ? 12 + 26 * live.level : 12,
                            spreadRadius: active ? 2 + 12 * live.level : 0,
                          ),
                        ],
                      ),
                      child:
                          starting
                              ? const Padding(
                                padding: EdgeInsets.all(24),
                                child: CircularProgressIndicator(
                                  strokeWidth: 3,
                                  color: Colors.white,
                                ),
                              )
                              : Icon(
                                active ? Icons.stop_rounded : Icons.mic_rounded,
                                color: Colors.white,
                                size: 38,
                              ),
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  time ?? (live.hasContent ? 'Tap to continue' : 'Tap to start'),
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: active ? Colors.red.shade400 : cs.onSurfaceVariant,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
          _SideButton(icon: Icons.bookmark_add_outlined, label: 'Save', onTap: onSave),
        ],
      ),
    );
  }
}

class _SideButton extends StatelessWidget {
  const _SideButton({required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton.filledTonal(
          onPressed: onTap,
          icon: Icon(icon),
          iconSize: 26,
          style: IconButton.styleFrom(minimumSize: const Size(56, 56)),
        ),
        const SizedBox(height: 4),
        Text(label, style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
      ],
    );
  }
}
