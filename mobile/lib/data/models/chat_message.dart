/// Structured summary of an executed Copilot task or workspace fallback note.
class ChatActionDetail {
  const ChatActionDetail({
    required this.badgeLabel,
    this.detailText,
    this.isWarning = false,
  });

  final String badgeLabel;
  final String? detailText;
  final bool isWarning;
}

/// Typed models for the workspace AI GTM Copilot chat feature.
class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.companyId,
    required this.role,
    required this.content,
    this.action,
    this.createdAt,
  });

  final int id;
  final int companyId;
  final String role;
  final String content;
  final Map<String, dynamic>? action;
  final String? createdAt;

  bool get isUser => role == 'user';

  bool get isPending => id < 0;

  /// Normalizes both multi-tool `action.actions[].result` and single-action
  /// fallback payloads into flat action result maps.
  List<Map<String, dynamic>> get _actionEntries {
    final map = action;
    if (map == null) return const [];
    final nested = map['actions'];
    if (nested is List) {
      return nested
          .whereType<Map>()
          .map((item) => item['result'])
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList();
    }
    return [map];
  }

  /// Human-readable badges summarizing workspace actions performed by Copilot.
  List<String> get actionBadges =>
      actionDetails.map((detail) => detail.badgeLabel).toSet().toList();

  /// Structured task outcome rows (label + item title/focus/error) for chat cards.
  List<ChatActionDetail> get actionDetails {
    const labels = <String, String>{
      'research_queued': 'Research queued',
      'research_completed': 'Research completed',
      'research_failed': 'Research needs attention',
      'plan_created': 'Plan draft saved',
      'agent_completed': 'AI teammate finished',
      'workflow_run_completed': 'Workflow completed',
      'openai_key_required': 'OpenAI key needed',
    };

    final details = <ChatActionDetail>[];
    for (final entry in _actionEntries) {
      final code = entry['action']?.toString();
      final error = entry['error']?.toString().trim();

      if (code != null && labels.containsKey(code)) {
        final label = labels[code]!;
        final subtitle = switch (code) {
          'plan_created' => _nonEmpty(entry['title']),
          'workflow_run_completed' => _nonEmpty(entry['workflow']),
          'agent_completed' => _nonEmpty(entry['agent']),
          'research_completed' || 'research_queued' =>
            _nonEmpty(entry['focus']) ?? _nonEmpty(entry['website']),
          'research_failed' => _nonEmpty(error) ?? _nonEmpty(entry['website']),
          _ => null,
        };
        details.add(
          ChatActionDetail(
            badgeLabel: label,
            detailText: subtitle,
            isWarning: code == 'research_failed' || code == 'openai_key_required',
          ),
        );
      } else if (error != null && error.isNotEmpty) {
        details.add(
          ChatActionDetail(
            badgeLabel: 'Action needs attention',
            detailText: error,
            isWarning: true,
          ),
        );
      }
    }
    return details;
  }

  bool get isFallbackResponse => action?['provider_error_fallback'] == true;

  static String? _nonEmpty(Object? raw) {
    final value = raw?.toString().trim();
    return (value == null || value.isEmpty) ? null : value;
  }

  /// Whether this assistant message modified workspace data that should be
  /// refreshed across Overview / Research / Workflows.
  bool get triggeredWorkspaceRefresh {
    const mutating = <String>{
      'research_queued',
      'research_completed',
      'research_failed',
      'agent_completed',
      'plan_created',
      'workflow_run_completed',
    };
    return _actionEntries.any(
      (entry) => mutating.contains(entry['action']?.toString()),
    );
  }

  factory ChatMessage.fromJson(Map<String, dynamic> json) => ChatMessage(
    id: (json['id'] as num?)?.toInt() ?? 0,
    companyId: (json['company_id'] as num?)?.toInt() ?? 0,
    role: json['role']?.toString() ?? 'assistant',
    content: json['content']?.toString() ?? '',
    action: json['action'] is Map
        ? Map<String, dynamic>.from(json['action'] as Map)
        : null,
    createdAt: json['created_at']?.toString(),
  );
}

class AiStatus {
  const AiStatus({required this.configured, this.model});

  final bool configured;
  final String? model;

  factory AiStatus.fromJson(Map<String, dynamic> json) => AiStatus(
    configured: json['configured'] == true,
    model: json['model']?.toString(),
  );
}

class ChatSendResult {
  const ChatSendResult({
    required this.user,
    required this.assistant,
    required this.providerConfigured,
  });

  final ChatMessage user;
  final ChatMessage assistant;
  final bool providerConfigured;

  factory ChatSendResult.fromJson(Map<String, dynamic> json) {
    final userMap = json['user'] is Map
        ? Map<String, dynamic>.from(json['user'] as Map)
        : const <String, dynamic>{};
    final assistantMap = json['assistant'] is Map
        ? Map<String, dynamic>.from(json['assistant'] as Map)
        : const <String, dynamic>{};
    return ChatSendResult(
      user: ChatMessage.fromJson(userMap),
      assistant: ChatMessage.fromJson(assistantMap),
      providerConfigured: json['provider_configured'] == true,
    );
  }
}
