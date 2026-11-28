import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models/chat_message.dart';
import 'core_providers.dart';
import 'session_provider.dart';
import 'settings_provider.dart';
import 'workspace_provider.dart';

class ChatState {
  const ChatState({
    required this.companyId,
    required this.messages,
    required this.aiConfigured,
    this.aiModel,
    this.sending = false,
    this.clearing = false,
  });

  const ChatState.empty()
    : companyId = null,
      messages = const [],
      aiConfigured = false,
      aiModel = null,
      sending = false,
      clearing = false;

  final int? companyId;
  final List<ChatMessage> messages;
  final bool aiConfigured;
  final String? aiModel;
  final bool sending;
  final bool clearing;

  ChatState copyWith({
    int? companyId,
    List<ChatMessage>? messages,
    bool? aiConfigured,
    String? aiModel,
    bool? sending,
    bool? clearing,
  }) => ChatState(
    companyId: companyId ?? this.companyId,
    messages: messages ?? this.messages,
    aiConfigured: aiConfigured ?? this.aiConfigured,
    aiModel: aiModel ?? this.aiModel,
    sending: sending ?? this.sending,
    clearing: clearing ?? this.clearing,
  );
}

class ChatController extends AsyncNotifier<ChatState> {
  @override
  Future<ChatState> build() async {
    final account = ref.watch(sessionProvider).value;
    final company = ref.watch(workspaceProvider).value?.selectedCompany;
    if (account == null || company == null) {
      return const ChatState.empty();
    }

    // Keep AI connection badge accurate if the user updates OpenAI key in Settings.
    ref.listen(apiKeysProvider, (prev, next) {
      if (prev != next && state.hasValue) {
        ref.invalidateSelf();
      }
    });

    final repo = ref.read(chatRepositoryProvider);
    final results = await Future.wait([
      repo.fetchMessages(company.id),
      repo.fetchAiStatus(),
    ]);
    final messages = results[0] as List<ChatMessage>;
    final aiStatus = results[1] as AiStatus;

    return ChatState(
      companyId: company.id,
      messages: messages,
      aiConfigured: aiStatus.configured,
      aiModel: aiStatus.model,
    );
  }

  Future<void> refresh() async {
    ref.invalidateSelf();
    await future;
  }

  Future<void> sendMessage(String rawText) async {
    final text = rawText.trim();
    final current = state.value;
    final companyId = current?.companyId;
    if (text.isEmpty || current == null || companyId == null || current.sending) {
      return;
    }

    final optimistic = ChatMessage(
      id: -DateTime.now().microsecondsSinceEpoch,
      companyId: companyId,
      role: 'user',
      content: text,
      createdAt: DateTime.now().toIso8601String(),
    );

    final baseMessages = List<ChatMessage>.from(current.messages);
    state = AsyncData(
      current.copyWith(
        messages: [...baseMessages, optimistic],
        sending: true,
      ),
    );

    try {
      final result = await ref
          .read(chatRepositoryProvider)
          .sendMessage(companyId, text);
      final latest = state.value ?? current;
      state = AsyncData(
        latest.copyWith(
          messages: [...baseMessages, result.user, result.assistant],
          aiConfigured: result.providerConfigured,
          sending: false,
        ),
      );
      if (result.assistant.triggeredWorkspaceRefresh) {
        ref.invalidate(workspaceProvider);
      }
    } catch (_) {
      final latest = state.value ?? current;
      state = AsyncData(
        latest.copyWith(
          messages: baseMessages,
          sending: false,
        ),
      );
      rethrow;
    }
  }

  Future<void> clearChat() async {
    final current = state.value;
    final companyId = current?.companyId;
    if (current == null || companyId == null || current.clearing) return;

    state = AsyncData(current.copyWith(clearing: true));
    try {
      await ref.read(chatRepositoryProvider).clearHistory(companyId);
      final latest = state.value ?? current;
      state = AsyncData(
        latest.copyWith(messages: const [], clearing: false),
      );
    } catch (_) {
      final latest = state.value ?? current;
      state = AsyncData(latest.copyWith(clearing: false));
      rethrow;
    }
  }
}

final chatProvider = AsyncNotifierProvider<ChatController, ChatState>(
  ChatController.new,
);
