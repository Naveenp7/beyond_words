import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/database/app_database.dart';
import '../../../core/router/route_names.dart';
import '../../../core/services/connectivity_service.dart';
import '../../../core/services/tts_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/ui_kit.dart';
import '../providers/ai_providers.dart';
import '../services/ai_service.dart';

class AiChatScreen extends ConsumerStatefulWidget {
  const AiChatScreen({super.key, this.initialPrompt});

  final String? initialPrompt;

  @override
  ConsumerState<AiChatScreen> createState() => _AiChatScreenState();
}

class _AiChatScreenState extends ConsumerState<AiChatScreen> {
  final _input = TextEditingController();
  final _focus = FocusNode();
  final _scroll = ScrollController();

  static const _suggestions = [
    (
      Icons.lightbulb_outline_rounded,
      'Explain simply',
      'Explain what "inflation" means in simple words.',
    ),
    (
      Icons.edit_note_rounded,
      'Write a message',
      'Help me write a short message to my doctor asking for an appointment next week.',
    ),
    (
      Icons.translate_rounded,
      'Translate',
      'Translate "Where is the nearest hospital?" into Malayalam, Hindi and Tamil.',
    ),
    (
      Icons.checklist_rounded,
      'Plan my day',
      'Break "clean my room" into small, easy steps with time estimates.',
    ),
    (
      Icons.sign_language_rounded,
      'Deaf awareness',
      'Give me 5 tips to tell people how to communicate with me as a Deaf person.',
    ),
    (
      Icons.summarize_rounded,
      'Summarise',
      'Summarise the main idea of a long text I will paste next.',
    ),
  ];

  @override
  void dispose() {
    _input.dispose();
    _focus.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _send([String? text]) {
    final value = (text ?? _input.text).trim();
    if (value.isEmpty) return;
    HapticFeedback.lightImpact();
    _input.clear();
    ref.read(chatControllerProvider.notifier).send(value);
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final chat = ref.watch(chatControllerProvider);
    final messages = ref.watch(activeChatMessagesProvider).valueOrNull ?? const <ChatMessage>[];
    final ai = ref.watch(aiServiceProvider);
    final online = ref.watch(connectivityStatusProvider).valueOrNull ?? true;
    final ctrl = ref.read(chatControllerProvider.notifier);

    final title =
        messages.isEmpty
            ? 'AI Assistant'
            : messages.firstWhere((m) => m.role == 'user', orElse: () => messages.first).content;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 20,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
            Text(
              ai.isConfigured ? 'Powered by ${ai.activeProviderName}' : 'Not configured',
              style: t.textTheme.bodySmall?.copyWith(color: t.colorScheme.onSurfaceVariant),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Conversations',
            icon: const Icon(Icons.forum_outlined),
            onPressed: () => _showConversations(context),
          ),
          IconButton(
            tooltip: 'New chat',
            icon: const Icon(Icons.add_comment_outlined),
            onPressed: ctrl.newConversation,
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            if (!online)
              _Banner(
                icon: Icons.wifi_off_rounded,
                text: 'You are offline. AI replies need an internet connection.',
                color: t.colorScheme.error,
              ),
            if (!ai.isConfigured)
              _Banner(
                icon: Icons.key_rounded,
                text: 'Add an NVIDIA or Gemini API key in Settings → AI.',
                color: AppColors.warning,
                onTap: () => context.pushNamed(RouteNames.settings),
              ),
            Expanded(
              child:
                  messages.isEmpty && !chat.isStreaming
                      ? _EmptyChat(onPick: _send)
                      : ListView.builder(
                        controller: _scroll,
                        reverse: true,
                        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                        itemCount: messages.length + (chat.isStreaming ? 1 : 0),
                        itemBuilder: (context, i) {
                          if (chat.isStreaming && i == 0) {
                            return _AssistantBubble(
                              text: chat.streamingText ?? '',
                              streaming: true,
                            );
                          }
                          final idx = messages.length - 1 - (i - (chat.isStreaming ? 1 : 0));
                          final m = messages[idx];
                          final isLast = idx == messages.length - 1;
                          return m.role == 'user'
                              ? _UserBubble(text: m.content)
                              : _AssistantBubble(
                                text: m.content,
                                streaming: false,
                                onRegenerate: isLast && !chat.isStreaming ? ctrl.regenerate : null,
                              );
                        },
                      ),
            ),
            if (chat.error != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 0, 14, 6),
                child: SurfaceCard(
                  padding: const EdgeInsets.fromLTRB(14, 6, 6, 6),
                  color: t.colorScheme.errorContainer,
                  borderColor: Colors.transparent,
                  child: Row(
                    children: [
                      Icon(Icons.error_outline_rounded, color: t.colorScheme.onErrorContainer),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          chat.error!,
                          style: TextStyle(color: t.colorScheme.onErrorContainer),
                        ),
                      ),
                      TextButton(onPressed: ctrl.regenerate, child: const Text('Retry')),
                      IconButton(
                        icon: const Icon(Icons.close_rounded),
                        onPressed: ctrl.dismissError,
                      ),
                    ],
                  ),
                ),
              ),
            _Composer(
              controller: _input,
              focusNode: _focus,
              streaming: chat.isStreaming,
              onSend: _send,
              onStop: ctrl.stop,
            ),
          ],
        ),
      ),
    );
  }

  void _showConversations(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder:
          (ctx) => DraggableScrollableSheet(
            expand: false,
            initialChildSize: 0.65,
            maxChildSize: 0.92,
            builder:
                (ctx, scroll) => Consumer(
                  builder: (ctx, ref, _) {
                    final heads = ref.watch(conversationHeadsProvider).valueOrNull ?? const [];
                    final current = ref.watch(chatControllerProvider).conversationId;
                    final ctrl = ref.read(chatControllerProvider.notifier);
                    return Column(
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(24, 0, 16, 8),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'Conversations',
                                  style: Theme.of(ctx).textTheme.titleLarge,
                                ),
                              ),
                              FilledButton.tonalIcon(
                                onPressed: () {
                                  ctrl.newConversation();
                                  Navigator.pop(ctx);
                                },
                                icon: const Icon(Icons.add_rounded),
                                label: const Text('New'),
                              ),
                            ],
                          ),
                        ),
                        Expanded(
                          child:
                              heads.isEmpty
                                  ? const EmptyHint(
                                    icon: Icons.forum_outlined,
                                    title: 'No conversations yet',
                                  )
                                  : ListView.builder(
                                    controller: scroll,
                                    padding: const EdgeInsets.fromLTRB(12, 0, 12, 24),
                                    itemCount: heads.length,
                                    itemBuilder: (ctx, i) {
                                      final h = heads[i];
                                      return ListTile(
                                        selected: h.conversationId == current,
                                        leading: const Icon(Icons.chat_bubble_outline_rounded),
                                        title: Text(
                                          h.content,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        subtitle: Text(
                                          '${h.createdAt.day}/${h.createdAt.month} · '
                                          '${h.createdAt.hour.toString().padLeft(2, '0')}:'
                                          '${h.createdAt.minute.toString().padLeft(2, '0')}',
                                        ),
                                        trailing: IconButton(
                                          tooltip: 'Delete',
                                          icon: const Icon(Icons.delete_outline_rounded),
                                          onPressed:
                                              () => ctrl.deleteConversation(h.conversationId),
                                        ),
                                        onTap: () {
                                          ctrl.openConversation(h.conversationId);
                                          Navigator.pop(ctx);
                                        },
                                      );
                                    },
                                  ),
                        ),
                      ],
                    );
                  },
                ),
          ),
    );
  }
}

class _Banner extends StatelessWidget {
  const _Banner({required this.icon, required this.text, required this.color, this.onTap});
  final IconData icon;
  final String text;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.container(context, color),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(
            children: [
              Icon(icon, size: 20, color: AppColors.onContainer(context, color)),
              const SizedBox(width: 10),
              Expanded(
                child: Text(text, style: TextStyle(color: AppColors.onContainer(context, color))),
              ),
              if (onTap != null) const Icon(Icons.chevron_right_rounded),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyChat extends StatelessWidget {
  const _EmptyChat({required this.onPick});
  final void Function(String) onPick;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
      children: [
        Center(
          child: Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [t.colorScheme.primary, AppColors.feature(context, AppColors.aiModule)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(24),
            ),
            child: Icon(Icons.auto_awesome_rounded, color: t.colorScheme.onPrimary, size: 36),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'How can I help today?',
          textAlign: TextAlign.center,
          style: t.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 6),
        Text(
          'Ask anything in English, മലയാളം, हिन्दी, தமிழ் or any Indian language.',
          textAlign: TextAlign.center,
          style: t.textTheme.bodyMedium?.copyWith(color: t.colorScheme.onSurfaceVariant),
        ),
        const SizedBox(height: 24),
        LayoutBuilder(
          builder: (context, c) {
            final w = (c.maxWidth - 10) / 2;
            return Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final s in _AiChatScreenState._suggestions)
                  SizedBox(
                    width: w,
                    child: SurfaceCard(
                      padding: const EdgeInsets.all(14),
                      onTap: () => onPick(s.$3),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(s.$1, color: t.colorScheme.primary),
                          const SizedBox(height: 8),
                          Text(
                            s.$2,
                            style: t.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            s.$3,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: t.textTheme.bodySmall?.copyWith(
                              color: t.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _UserBubble extends StatelessWidget {
  const _UserBubble({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Align(
      alignment: Alignment.centerRight,
      child: GestureDetector(
        onLongPress: () {
          Clipboard.setData(ClipboardData(text: text));
          showAppSnack(context, 'Copied');
        },
        child: Container(
          margin: const EdgeInsets.only(left: 48, top: 6, bottom: 6),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: cs.primary,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(20),
              topRight: Radius.circular(20),
              bottomLeft: Radius.circular(20),
              bottomRight: Radius.circular(6),
            ),
          ),
          child: SelectableText(
            text,
            style: TextStyle(color: cs.onPrimary, fontSize: 16, height: 1.4),
          ),
        ),
      ),
    );
  }
}

class _AssistantBubble extends ConsumerWidget {
  const _AssistantBubble({required this.text, required this.streaming, this.onRegenerate});
  final String text;
  final bool streaming;
  final VoidCallback? onRegenerate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context);
    final cs = t.colorScheme;
    return Padding(
      padding: const EdgeInsets.only(top: 6, bottom: 6, right: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 32,
            height: 32,
            margin: const EdgeInsets.only(top: 2, right: 10),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [cs.primary, AppColors.feature(context, AppColors.aiModule)],
              ),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(Icons.auto_awesome_rounded, color: cs.onPrimary, size: 18),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                  decoration: BoxDecoration(
                    color: cs.surfaceContainerHigh,
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(6),
                      topRight: Radius.circular(20),
                      bottomLeft: Radius.circular(20),
                      bottomRight: Radius.circular(20),
                    ),
                  ),
                  child:
                      text.isEmpty && streaming
                          ? const _Thinking()
                          : MarkdownBody(
                            data: streaming ? '$text ▍' : text,
                            selectable: !streaming,
                            styleSheet: MarkdownStyleSheet.fromTheme(t).copyWith(
                              p: t.textTheme.bodyLarge?.copyWith(fontSize: 16, height: 1.5),
                              listBullet: t.textTheme.bodyLarge?.copyWith(fontSize: 16),
                              code: t.textTheme.bodyMedium?.copyWith(
                                fontFamily: 'monospace',
                                backgroundColor: cs.surfaceContainerHighest,
                              ),
                              blockquoteDecoration: BoxDecoration(
                                color: cs.surfaceContainerHighest,
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                          ),
                ),
                if (!streaming)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Row(
                      children: [
                        _MiniAction(
                          icon: Icons.copy_rounded,
                          tooltip: 'Copy',
                          onTap: () {
                            Clipboard.setData(ClipboardData(text: text));
                            showAppSnack(context, 'Copied');
                          },
                        ),
                        _MiniAction(
                          icon: Icons.volume_up_rounded,
                          tooltip: 'Read aloud',
                          onTap: () => ref.read(ttsServiceProvider).speak(_plain(text)),
                        ),
                        if (onRegenerate != null)
                          _MiniAction(
                            icon: Icons.refresh_rounded,
                            tooltip: 'Regenerate',
                            onTap: onRegenerate!,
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

  static String _plain(String md) =>
      md.replaceAll(RegExp(r'[*_`#>]'), '').replaceAll(RegExp(r'\[(.*?)\]\(.*?\)'), r'$1');
}

class _MiniAction extends StatelessWidget {
  const _MiniAction({required this.icon, required this.tooltip, required this.onTap});
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: tooltip,
      onPressed: onTap,
      icon: Icon(icon, size: 18),
      visualDensity: VisualDensity.compact,
      style: IconButton.styleFrom(minimumSize: const Size(40, 40)),
      color: Theme.of(context).colorScheme.onSurfaceVariant,
    );
  }
}

class _Thinking extends StatefulWidget {
  const _Thinking();

  @override
  State<_Thinking> createState() => _ThinkingState();
}

class _ThinkingState extends State<_Thinking> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.primary;
    return SizedBox(
      height: 22,
      child: AnimatedBuilder(
        animation: _c,
        builder:
            (_, __) => Row(
              children: List.generate(3, (i) {
                final v = ((_c.value * 3 - i) % 3);
                final o = v < 1 ? 0.35 + 0.65 * (1 - (v - 0.5).abs() * 2) : 0.35;
                return Container(
                  margin: const EdgeInsets.only(right: 6),
                  width: 9,
                  height: 9,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: o),
                    shape: BoxShape.circle,
                  ),
                );
              }),
            ),
      ),
    );
  }
}

class _Composer extends StatelessWidget {
  const _Composer({
    required this.controller,
    required this.focusNode,
    required this.streaming,
    required this.onSend,
    required this.onStop,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final bool streaming;
  final void Function([String?]) onSend;
  final VoidCallback onStop;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
      decoration: BoxDecoration(
        color: cs.surface,
        border: Border(top: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.4))),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: TextField(
              controller: controller,
              focusNode: focusNode,
              minLines: 1,
              maxLines: 6,
              textCapitalization: TextCapitalization.sentences,
              keyboardType: TextInputType.multiline,
              decoration: InputDecoration(
                hintText: 'Message Beyond Words AI…',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(26),
                  borderSide: BorderSide.none,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(26),
                  borderSide: BorderSide.none,
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(26),
                  borderSide: BorderSide(color: cs.primary, width: 1.5),
                ),
                contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              ),
            ),
          ),
          const SizedBox(width: 8),
          ValueListenableBuilder<TextEditingValue>(
            valueListenable: controller,
            builder: (context, value, _) {
              final canSend = value.text.trim().isNotEmpty;
              return IconButton.filled(
                tooltip: streaming ? 'Stop' : 'Send',
                onPressed: streaming ? onStop : (canSend ? () => onSend() : null),
                style: IconButton.styleFrom(minimumSize: const Size(52, 52)),
                icon: Icon(streaming ? Icons.stop_rounded : Icons.arrow_upward_rounded),
              );
            },
          ),
        ],
      ),
    );
  }
}
