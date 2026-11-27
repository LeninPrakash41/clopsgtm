class UserProfile {
  const UserProfile({
    required this.id,
    required this.email,
    required this.fullName,
    this.superadmin = false,
  });

  final int id;
  final String email;
  final String fullName;
  final bool superadmin;

  factory UserProfile.fromJson(Map<String, dynamic> json) => UserProfile(
    id: (json['id'] as num?)?.toInt() ?? 0,
    email: json['email']?.toString() ?? '',
    fullName: json['full_name']?.toString() ?? 'Founder',
    superadmin: json['superadmin'] == true,
  );
}

class OrganizationInfo {
  const OrganizationInfo({required this.id, required this.name});

  final int id;
  final String name;

  factory OrganizationInfo.fromJson(Map<String, dynamic> json) =>
      OrganizationInfo(
        id: (json['id'] as num?)?.toInt() ?? 0,
        name: json['name']?.toString() ?? 'Your organization',
      );
}

class SubscriptionInfo {
  const SubscriptionInfo({required this.planCode, required this.status});

  final String planCode;
  final String status;

  factory SubscriptionInfo.fromJson(Map<String, dynamic> json) =>
      SubscriptionInfo(
        planCode: json['plan_code']?.toString() ?? 'free',
        status: json['status']?.toString() ?? 'active',
      );
}

class Account {
  const Account({
    required this.user,
    required this.role,
    this.token,
    this.organization,
    this.subscription,
  });

  final String? token;
  final UserProfile user;
  final OrganizationInfo? organization;
  final String role;
  final SubscriptionInfo? subscription;

  factory Account.fromJson(Map<String, dynamic> json) {
    final userMap = json['user'] is Map
        ? Map<String, dynamic>.from(json['user'] as Map)
        : const <String, dynamic>{};
    final orgMap = json['organization'] is Map
        ? Map<String, dynamic>.from(json['organization'] as Map)
        : null;
    final subMap = json['subscription'] is Map
        ? Map<String, dynamic>.from(json['subscription'] as Map)
        : null;

    return Account(
      token: json['token']?.toString(),
      user: UserProfile.fromJson(userMap),
      organization: orgMap == null ? null : OrganizationInfo.fromJson(orgMap),
      role: json['role']?.toString() ?? 'member',
      subscription: subMap == null ? null : SubscriptionInfo.fromJson(subMap),
    );
  }
}
