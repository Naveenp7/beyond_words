import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/ui_constants.dart';
import '../../../core/database/app_database.dart';
import '../../../core/services/connectivity_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../reading/services/tts_service.dart';
import '../../speech/services/speech_to_text_service.dart';
import '../providers/ai_providers.dart';
import '../services/ai_service.dart';

class AiChatScreen extends ConsumerStatefulWidget {
  const AiChatScreen({super.key});

  @override
  ConsumerState<AiChatScreen> createState() => _AiChatScreenState();
}

class _AiChatScreenState extends ConsumerState<AiChatScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  bool _isReplying = false;
  bool _isVoiceRecording = false;
  String? _currentlySpeakingMessageId;

  final List<Map<String, dynamic>> _promptPresets = [
    {
      'icon': Icons.format_paint_rounded,
      'label': 'Simplify writing',
      'prompt': 'Please simplify this text readability for clarity:',
    },
    {
      'icon': Icons.summarize_rounded,
      'label': 'Summarize key points',
      'prompt': 'Summarize the main takeaways of this text into 3 bullet points:',
    },
    {
      'icon': Icons.psychology_rounded,
      'label': 'ADHD Focus Tip',
      'prompt': 'Give me 3 practical focus tips for studying with ADHD.',
    },
    {
      'icon': Icons.translate_rounded,
      'label': 'Malayalam explanation',
      'prompt': 'Explain the concept of accessibility in simple Malayalam.',
    },
    {
      'icon': Icons.self_improvement_rounded,
      'label': 'Sensory overload guide',
      'prompt': 'Provide a step-by-step checklist to manage sensory overload in public spaces.',
    },
  ];

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    try {
      ref.read(ttsServiceProvider).stop();
    } catch (_) {}
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _sendMessage({String? overrideText}) async {
    final text = overrideText ?? _messageController.text.trim();
    if (text.isEmpty) return;

    final isConnected = await ref.read(isConnectedProvider.future);
    if (!isConnected) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('You are offline. AI features require an active internet connection.'),
            backgroundColor: Colors.red,
          ),
        );
      }
      return;
    }

    if (overrideText == null) {
      _messageController.clear();
    }

    setState(() {
      _isReplying = true;
    });
    _scrollToBottom();

    final activeId = ref.read(activeConversationIdProvider);
    final service = ref.read(aiServiceProvider);

    final res = await service.sendChatMessage(
      conversationId: activeId,
      messageContent: text,
    );

    res.when(
      success: (_) {
        setState(() {
          _isReplying = false;
        });
        _scrollToBottom();
      },
      failure: (msg, _) {
        setState(() {
          _isReplying = false;
        });
        if (mounted) {
          showDialog<void>(
            context: context,
            builder: (context) => AlertDialog(
              title: const Text('AI Service Notice'),
              content: Text(msg),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('OK'),
                ),
              ],
            ),
          );
        }
      },
    );
  }

  Future<void> _toggleVoiceInput() async {
    final stt = ref.read(speechToTextServiceProvider);

    if (_isVoiceRecording) {
      setState(() => _isVoiceRecording = false);
      await stt.stopListening();
      return;
    }

    final initialized = await stt.initialize();
    if (!initialized) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Microphone access unavailable.')),
        );
      }
      return;
    }

    setState(() => _isVoiceRecording = true);

    await stt.startListening(
      localeId: 'en_US',
      onResult: (words, isFinal) {
        if (words.isNotEmpty) {
          setState(() {
            _messageController.text = words;
          });
        }
        if (isFinal) {
          setState(() => _isVoiceRecording = false);
        }
      },
      onSoundLevelChange: (_) {},
    );
  }

  Future<void> _speakMessage(int messageId, String text) async {
    final tts = ref.read(ttsServiceProvider);

    if (_currentlySpeakingMessageId == messageId.toString()) {
      await tts.stop();
      setState(() => _currentlySpeakingMessageId = null);
      return;
    }

    setState(() => _currentlySpeakingMessageId = messageId.toString());
    await tts.speak(text);
    if (mounted) {
      setState(() => _currentlySpeakingMessageId = null);
    }
  }

  Future<void> _clearChat() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear Chat History?'),
        content: const Text('This will permanently delete all messages in this conversation.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('CANCEL'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('CLEAR'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      final activeId = ref.read(activeConversationIdProvider);
      await ref.read(aiServiceProvider).clearConversation(activeId);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Chat history cleared')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final messagesStream = ref.watch(activeChatMessagesProvider);
    final isOnline = ref.watch(connectivityStatusProvider).value ?? true;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.aiModule.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.auto_awesome_rounded,
                color: AppColors.aiModule,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'AI Assistant',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
                Row(
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: isOnline ? Colors.green : Colors.red,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      isOnline ? 'Llama 3.2 Vision • Online' : 'Offline',
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontSize: 11,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_sweep_rounded),
            tooltip: 'Clear Chat History',
            onPressed: _clearChat,
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            // ── Messages bubble list ──
            Expanded(
              child: messagesStream.when(
                data: (messages) {
                  if (messages.isEmpty) {
                    return _buildEmptyChatPlaceholder(theme);
                  }

                  WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToBottom());

                  return ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                    itemCount: messages.length,
                    itemBuilder: (context, index) {
                      final msg = messages[index];
                      final isUser = msg.role == 'user';
                      return _buildMessageBubble(msg, isUser, theme);
                    },
                  );
                },
                loading: () => const Center(
                  child: CircularProgressIndicator(),
                ),
                error: (err, _) => Center(child: Text('Failed to load chat: $err')),
              ),
            ),

            // ── Thinking Indicator ──
            if (_isReplying)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                alignment: Alignment.centerLeft,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppColors.aiModuleLight,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.aiModule,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'AI is thinking...',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: AppColors.aiModule,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

            // ── Shortcuts chips panel ──
            _buildShortcutBar(theme),

            // ── Modern Floating Input Bar ──
            _buildMessageInputArea(theme, isOnline),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyChatPlaceholder(ThemeData theme) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.aiModuleLight,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: AppColors.aiModule.withValues(alpha: 0.15),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: const Icon(
                Icons.auto_awesome_rounded,
                size: 48,
                color: AppColors.aiModule,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'How can I help you today?',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
                fontSize: 18,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Ask accessibility questions, simplify complex paragraphs, get ADHD focus strategies, or translate into Malayalam.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                height: 1.35,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),

            // Quick Starter Grid
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: _promptPresets.take(4).map((preset) {
                return ActionChip(
                  avatar: Icon(preset['icon'] as IconData, size: 16, color: AppColors.aiModule),
                  label: Text(preset['label'] as String, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                  backgroundColor: theme.colorScheme.surface,
                  side: BorderSide(color: theme.colorScheme.outlineVariant.withValues(alpha: 0.6)),
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                  onPressed: () => _sendMessage(overrideText: preset['prompt'] as String),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMessageBubble(ChatMessage msg, bool isUser, ThemeData theme) {
    final isSpeaking = _currentlySpeakingMessageId == msg.id.toString();

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!isUser) ...[
                CircleAvatar(
                  radius: 14,
                  backgroundColor: AppColors.aiModuleLight,
                  child: const Icon(Icons.auto_awesome_rounded, size: 14, color: AppColors.aiModule),
                ),
                const SizedBox(width: 8),
              ],
              Flexible(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: isUser
                        ? AppColors.aiModule
                        : theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.55),
                    borderRadius: BorderRadius.only(
                      topLeft: const Radius.circular(18),
                      topRight: const Radius.circular(18),
                      bottomLeft: Radius.circular(isUser ? 18 : 4),
                      bottomRight: Radius.circular(isUser ? 4 : 18),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.04),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
                    border: isUser
                        ? null
                        : Border.all(
                            color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
                          ),
                  ),
                  child: MarkdownBody(
                    data: msg.content,
                    selectable: true,
                    styleSheet: MarkdownStyleSheet(
                      p: TextStyle(
                        color: isUser ? Colors.white : theme.colorScheme.onSurface,
                        fontSize: 15,
                        height: 1.4,
                      ),
                      strong: TextStyle(
                        color: isUser ? Colors.white : theme.colorScheme.onSurface,
                        fontWeight: FontWeight.bold,
                      ),
                      listBullet: TextStyle(
                        color: isUser ? Colors.white : theme.colorScheme.onSurface,
                      ),
                      code: TextStyle(
                        backgroundColor: isUser
                            ? Colors.white.withValues(alpha: 0.15)
                            : theme.colorScheme.surface,
                        color: isUser ? Colors.white : theme.colorScheme.primary,
                        fontSize: 13,
                        fontFamily: 'monospace',
                      ),
                      codeblockDecoration: BoxDecoration(
                        color: theme.colorScheme.surface,
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),

          // Message Action Row (Copy & Speak)
          Padding(
            padding: EdgeInsets.only(left: isUser ? 0 : 36, top: 4, right: isUser ? 4 : 0),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: const Icon(Icons.copy_rounded, size: 16),
                  visualDensity: VisualDensity.compact,
                  tooltip: 'Copy text',
                  color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.7),
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: msg.content));
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Message copied to clipboard')),
                    );
                  },
                ),
                if (!isUser) ...[
                  IconButton(
                    icon: Icon(
                      isSpeaking ? Icons.stop_circle_rounded : Icons.volume_up_rounded,
                      size: 16,
                      color: isSpeaking ? AppColors.aiModule : theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.7),
                    ),
                    visualDensity: VisualDensity.compact,
                    tooltip: isSpeaking ? 'Stop reading' : 'Read aloud',
                    onPressed: () => _speakMessage(msg.id, msg.content),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildShortcutBar(ThemeData theme) {
    return Container(
      height: 44,
      margin: const EdgeInsets.only(bottom: 6),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: _promptPresets.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final item = _promptPresets[index];
          return ActionChip(
            avatar: Icon(item['icon'] as IconData, size: 14, color: AppColors.aiModule),
            label: Text(item['label'] as String, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
            backgroundColor: theme.colorScheme.surface,
            side: BorderSide(color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5)),
            padding: const EdgeInsets.symmetric(horizontal: 6),
            onPressed: () => _sendMessage(overrideText: item['prompt'] as String),
          );
        },
      ),
    );
  }

  Widget _buildMessageInputArea(ThemeData theme, bool isOnline) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 8, 14, 12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: Border(
          top: BorderSide(
            color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
          ),
        ),
      ),
      child: Row(
        children: [
          // Voice Input Button
          IconButton(
            icon: Icon(
              _isVoiceRecording ? Icons.mic_rounded : Icons.mic_none_rounded,
              color: _isVoiceRecording ? Colors.red : theme.colorScheme.onSurfaceVariant,
            ),
            tooltip: _isVoiceRecording ? 'Stop voice input' : 'Voice input',
            onPressed: isOnline ? _toggleVoiceInput : null,
          ),

          // Message Input Field
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.4),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: theme.colorScheme.outlineVariant.withValues(alpha: 0.4),
                ),
              ),
              child: TextField(
                controller: _messageController,
                enabled: isOnline,
                minLines: 1,
                maxLines: 4,
                decoration: InputDecoration(
                  hintText: isOnline
                      ? (_isVoiceRecording ? 'Listening to voice...' : 'Ask AI anything...')
                      : 'Connect to internet to use AI...',
                  hintStyle: TextStyle(
                    fontSize: 14,
                    color: _isVoiceRecording
                        ? Colors.red
                        : theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.6),
                  ),
                  border: InputBorder.none,
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(vertical: 10),
                ),
                onSubmitted: (_) => _sendMessage(),
              ),
            ),
          ),

          const SizedBox(width: 8),

          // Send Button
          IconButton.filled(
            icon: const Icon(Icons.arrow_upward_rounded, size: 20),
            style: IconButton.styleFrom(
              backgroundColor: AppColors.aiModule,
              foregroundColor: Colors.white,
            ),
            onPressed: isOnline && !_isReplying ? () => _sendMessage() : null,
          ),
        ],
      ),
    );
  }
}
