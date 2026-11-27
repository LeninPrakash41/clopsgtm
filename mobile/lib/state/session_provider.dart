import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models/account.dart';
import 'core_providers.dart';

class SessionController extends AsyncNotifier<Account?> {
  @override
  Future<Account?> build() async {
    final storage = ref.read(sessionStorageProvider);
    final savedToken = await storage.readToken();
    if (savedToken == null) return null;

    ref.read(authTokenProvider.notifier).setToken(savedToken);
    try {
      return await ref.read(authRepositoryProvider).fetchMe();
    } catch (_) {
      ref.read(authTokenProvider.notifier).setToken(null);
      await storage.clearToken();
      return null;
    }
  }

  Future<void> signIn({
    required String email,
    required String password,
  }) async {
    final account = await ref
        .read(authRepositoryProvider)
        .login(email: email, password: password);
    await _persistSession(account);
  }

  Future<void> register({
    required String fullName,
    required String organizationName,
    required String websiteUrl,
    required String email,
    required String password,
  }) async {
    final account = await ref
        .read(authRepositoryProvider)
        .register(
          fullName: fullName,
          organizationName: organizationName,
          websiteUrl: websiteUrl,
          email: email,
          password: password,
        );
    await _persistSession(account);
  }

  Future<void> signOut() async {
    await ref.read(sessionStorageProvider).clearToken();
    ref.read(authTokenProvider.notifier).setToken(null);
    state = const AsyncData(null);
  }

  Future<void> _persistSession(Account account) async {
    final token = account.token;
    if (token != null && token.isNotEmpty) {
      await ref.read(sessionStorageProvider).saveToken(token);
      ref.read(authTokenProvider.notifier).setToken(token);
    }
    state = AsyncData(account);
  }
}

final sessionProvider = AsyncNotifierProvider<SessionController, Account?>(
  SessionController.new,
);
