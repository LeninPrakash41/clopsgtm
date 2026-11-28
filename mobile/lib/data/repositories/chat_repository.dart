import '../../core/network/api_client.dart';
import '../models/chat_message.dart';

class ChatRepository {
  const ChatRepository(this._api);

  final ApiClient _api;

  Future<List<ChatMessage>> fetchMessages(int companyId) async {
    final data = await _api.get('/api/companies/$companyId/chat');
    if (data is! List) return const [];
    return data
        .whereType<Map>()
        .map((row) => ChatMessage.fromJson(Map<String, dynamic>.from(row)))
        .toList();
  }

  Future<AiStatus> fetchAiStatus() async {
    final data = await _api.get('/api/ai/status');
    return AiStatus.fromJson(
      data is Map ? Map<String, dynamic>.from(data) : const {},
    );
  }

  Future<ChatSendResult> sendMessage(int companyId, String message) async {
    final data = await _api.post(
      '/api/companies/$companyId/chat',
      body: {'message': message},
    );
    return ChatSendResult.fromJson(
      data is Map ? Map<String, dynamic>.from(data) : const {},
    );
  }

  Future<void> clearHistory(int companyId) async {
    await _api.delete('/api/companies/$companyId/chat');
  }
}
