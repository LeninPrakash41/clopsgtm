import '../../core/network/api_client.dart';
import '../models/api_key_info.dart';

class SettingsRepository {
  const SettingsRepository(this._api);

  final ApiClient _api;

  Future<List<ApiKeyInfo>> fetchApiKeys() async {
    final data = await _api.get('/api/settings/api-keys') as List;
    return data
        .map((e) => ApiKeyInfo.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList(growable: false);
  }

  Future<ApiKeyInfo> saveApiKey({
    required String provider,
    required String label,
    required String secret,
  }) async {
    final data = await _api.post(
      '/api/settings/api-keys',
      body: {'provider': provider, 'label': label, 'secret': secret},
    );
    return ApiKeyInfo.fromJson(Map<String, dynamic>.from(data as Map));
  }
}
