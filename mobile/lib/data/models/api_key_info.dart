class ApiKeyInfo {
  const ApiKeyInfo({
    required this.id,
    required this.provider,
    required this.label,
    required this.hint,
  });

  final int id;
  final String provider;
  final String label;
  final String hint;

  factory ApiKeyInfo.fromJson(Map<String, dynamic> json) => ApiKeyInfo(
    id: (json['id'] as num).toInt(),
    provider: json['provider']?.toString() ?? '',
    label: json['label']?.toString() ?? '',
    hint: json['hint']?.toString() ?? '',
  );
}
