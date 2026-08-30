import 'package:flutter/material.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/ui_constants.dart';
import '../../../core/database/app_database.dart';
import '../../../core/services/connectivity_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/loading_indicator.dart';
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

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: UIConstants.animFast,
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
            content: Text('You are offline. LLM features require an internet connection.'),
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
              title: const Text('AI Service Error'),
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

  void _triggerShortcut(String prompt) {
    _sendMessage(overrideText: prompt);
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
        title: const Text('AI Accessibility Assistant'),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_sweep_rounded),
            tooltip: 'Clear Chat',
            onPressed: _clearChat,
          ),
        ],
        bottom: !isOnline
            ? PreferredSize(
                preferredSize: const Size.fromHeight(30),
                child: Container(
                  color: Colors.red,
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: const Text(
                    'Offline — AI Features Disabled',
                    style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
                    textAlign: TextAlign.center,
                  ),
                ),
              )
            : null,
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
                  
                  // Scroll to bottom when list builds
                  WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToBottom());

                  return ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.all(UIConstants.spacingMd),
                    itemCount: messages.length,
                    itemBuilder: (context, index) {
                      final msg = messages[index];
                      final isUser = msg.role == 'user';
                      return _buildMessageBubble(msg, isUser, theme);
                    },
                  );
                },
                loading: () => const LoadingIndicator(message: 'Loading chat history...'),
                error: (err, _) => Center(child: Text('Failed to load chat: $err')),
              ),
            ),

            if (_isReplying)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Center(
                  child: SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                ),
              ),

            // ── Shortcuts chips panel ──
            _buildShortcutBar(theme),

            // ── Input area ──
            _buildMessageInputArea(theme, isOnline),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyChatPlaceholder(ThemeData theme) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.smart_toy_rounded,
              size: 80,
              color: theme.colorScheme.primary.withValues(alpha: 0.3),
            ),
            const SizedBox(height: 16),
            Text(
              'How can I help you today?',
              style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              'Ask me accessibility tips, request summaries, or simplify complex paragraphs.',
              style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMessageBubble(ChatMessage msg, bool isUser, ThemeData theme) {
    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 6),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.8,
        ),
        decoration: BoxDecoration(
          color: isUser
              ? theme.colorScheme.primary
              : theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.8),
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: Radius.circular(isUser ? 16 : 4),
            bottomRight: Radius.circular(isUser ? 4 : 16),
          ),
        ),
        child: MarkdownBody(
          data: msg.content,
          styleSheet: MarkdownStyleSheet(
            p: TextStyle(
              color: isUser ? Colors.white : theme.colorScheme.onSurface,
              fontSize: 16,
            ),
            listBullet: TextStyle(
              color: isUser ? Colors.white : theme.colorScheme.onSurface,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildShortcutBar(ThemeData theme) {
    return Container(
      height: 48,
      margin: const EdgeInsets.only(bottom: 4),
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: UIConstants.spacingMd),
        children: [
          _buildShortcutChip('Explain text', 'Please explain this segment simply:', theme),
          _buildShortcutChip('Simplify writing', 'Please simplify this text readability:', theme),
          _buildShortcutChip('ADHD Tip', 'Give me 3 practical focus tips for study sessions.', theme),
          _buildShortcutChip('Autism Tip', 'Provide a checklist to manage sensory overload at work.', theme),
        ],
      ),
    );
  }

  Widget _buildShortcutChip(String label, String prompt, ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: ActionChip(
        label: Text(label, style: const TextStyle(fontSize: 12)),
        onPressed: () => _triggerShortcut(prompt),
        backgroundColor: AppColors.aiModuleLight,
        labelStyle: const TextStyle(color: AppColors.aiModule),
      ),
    );
  }

  Widget _buildMessageInputArea(ThemeData theme, bool isOnline) {
    return Container(
      padding: const EdgeInsets.all(UIConstants.spacingSm),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: Border(
          top: BorderSide(
            color: theme.colorScheme.outlineVariant,
          ),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _messageController,
              enabled: isOnline,
              decoration: InputDecoration(
                hintText: isOnline ? 'Ask me anything...' : 'LLM features require online connection...',
                border: InputBorder.none,
                filled: false,
              ),
              onSubmitted: (_) => _sendMessage(),
            ),
          ),
          IconButton(
            icon: Icon(Icons.send_rounded, color: isOnline ? theme.colorScheme.primary : Colors.grey),
            onPressed: isOnline ? () => _sendMessage() : null,
          ),
        ],
      ),
    );
  }
}
