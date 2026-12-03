import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../data/models/api_key_info.dart';
import 'core_providers.dart';
import 'session_provider.dart';

final appVersionProvider = FutureProvider<String>((ref) async {
  try {
    final info = await PackageInfo.fromPlatform();
    if (info.version.isEmpty) return '';
    return info.buildNumber.isNotEmpty
        ? 'v${info.version} (${info.buildNumber})'
        : 'v${info.version}';
  } catch (_) {
    return '';
  }
});

class ApiKeysController extends AsyncNotifier<List<ApiKeyInfo>> {
  @override
  Future<List<ApiKeyInfo>> build() async {
    final account = ref.watch(sessionProvider).value;
    if (account == null) return const [];
    return ref.read(settingsRepositoryProvider).fetchApiKeys();
  }

  Future<void> connectOpenAi(String secret) async {
    await ref
        .read(settingsRepositoryProvider)
        .saveApiKey(provider: 'openai', label: 'OpenAI', secret: secret);
    ref.invalidateSelf();
    await future;
  }
}

final apiKeysProvider =
    AsyncNotifierProvider<ApiKeysController, List<ApiKeyInfo>>(
      ApiKeysController.new,
    );
