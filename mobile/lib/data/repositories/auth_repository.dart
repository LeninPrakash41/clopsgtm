import '../../core/network/api_client.dart';
import '../models/account.dart';

class AuthRepository {
  const AuthRepository(this._api);

  final ApiClient _api;

  Future<Account> fetchMe() async {
    final data = await _api.request(
      '/api/auth/me',
      allowUnauthorizedCallback: false,
    );
    return Account.fromJson(Map<String, dynamic>.from(data as Map));
  }

  Future<Account> login({
    required String email,
    required String password,
  }) async {
    final data = await _api.post(
      '/api/auth/login',
      body: {'email': email, 'password': password},
    );
    return Account.fromJson(Map<String, dynamic>.from(data as Map));
  }

  Future<Account> register({
    required String fullName,
    required String organizationName,
    required String websiteUrl,
    required String email,
    required String password,
  }) async {
    final data = await _api.post(
      '/api/auth/register',
      body: {
        'full_name': fullName,
        'organization_name': organizationName,
        'website_url': websiteUrl,
        'email': email,
        'password': password,
      },
    );
    return Account.fromJson(Map<String, dynamic>.from(data as Map));
  }

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    await _api.post(
      '/api/auth/change-password',
      body: {
        'current_password': currentPassword,
        'new_password': newPassword,
      },
    );
  }

  Future<void> deleteAccount({required String password}) async {
    await _api.post(
      '/api/auth/delete-account',
      body: {'password': password},
    );
  }
}
