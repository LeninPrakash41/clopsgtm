import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models/account.dart';
import 'core_providers.dart';

/// Minimum duration the branded splash screen stays visible on cold start.
final splashDurationProvider = Provider<Duration>(
  (ref) => const Duration(milliseconds: 2600),
);

/// Tracks whether the user has already completed or skipped pre-login onboarding.
class OnboardingSeenController extends AsyncNotifier<bool> {
  @override
  Future<bool> build() => ref.read(sessionStorageProvider).readOnboardingSeen();

  Future<void> complete({bool startInRegisterMode = false}) async {
    ref.read(authInitialCreatingProvider.notifier).set(startInRegisterMode);
    await ref.read(sessionStorageProvider).markOnboardingSeen();
    state = const AsyncData(true);
  }
}

final onboardingSeenProvider =
    AsyncNotifierProvider<OnboardingSeenController, bool>(
      OnboardingSeenController.new,
    );

/// Controls whether [AuthScreen] opens on the Register or Sign-in tab.
class AuthInitialCreatingNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void set(bool value) => state = value;
}

final authInitialCreatingProvider =
    NotifierProvider<AuthInitialCreatingNotifier, bool>(
      AuthInitialCreatingNotifier.new,
    );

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
    ref.read(authInitialCreatingProvider.notifier).set(false);
    state = const AsyncData(null);
  }

  Future<void> deleteAccount({required String password}) async {
    await ref.read(authRepositoryProvider).deleteAccount(password: password);
    await signOut();
  }

  Future<void> _persistSession(Account account) async {
    final token = account.token;
    if (token != null && token.isNotEmpty) {
      await ref.read(sessionStorageProvider).saveToken(token);
      ref.read(authTokenProvider.notifier).setToken(token);
    }
    await ref.read(sessionStorageProvider).markOnboardingSeen();
    state = AsyncData(account);
  }
}

final sessionProvider = AsyncNotifierProvider<SessionController, Account?>(
  SessionController.new,
);
