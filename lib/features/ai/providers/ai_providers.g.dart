// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'ai_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

String _$activeChatMessagesHash() =>
    r'd5a17b9bd8658ad45734f1f43cfbab7adfadd3b5';

/// Watches list of chat messages for current thread.
///
/// Copied from [activeChatMessages].
@ProviderFor(activeChatMessages)
final activeChatMessagesProvider =
    AutoDisposeStreamProvider<List<ChatMessage>>.internal(
      activeChatMessages,
      name: r'activeChatMessagesProvider',
      debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
          ? null
          : _$activeChatMessagesHash,
      dependencies: null,
      allTransitiveDependencies: null,
    );

@Deprecated('Will be removed in 3.0. Use Ref instead')
// ignore: unused_element
typedef ActiveChatMessagesRef = AutoDisposeStreamProviderRef<List<ChatMessage>>;
String _$activeConversationIdHash() =>
    r'006e6e52c5aa3a2871a0340e380d37ed1ee5c4f4';

/// Active conversation ID provider.
///
/// Copied from [ActiveConversationId].
@ProviderFor(ActiveConversationId)
final activeConversationIdProvider =
    AutoDisposeNotifierProvider<ActiveConversationId, String>.internal(
      ActiveConversationId.new,
      name: r'activeConversationIdProvider',
      debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
          ? null
          : _$activeConversationIdHash,
      dependencies: null,
      allTransitiveDependencies: null,
    );

typedef _$ActiveConversationId = AutoDisposeNotifier<String>;
// ignore_for_file: type=lint
// ignore_for_file: subtype_of_sealed_class, invalid_use_of_internal_member, invalid_use_of_visible_for_testing_member, deprecated_member_use_from_same_package
