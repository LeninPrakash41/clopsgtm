class Company {
  const Company({
    required this.id,
    required this.name,
    required this.websiteUrl,
    this.createdAt,
  });

  final int id;
  final String name;
  final String websiteUrl;
  final String? createdAt;

  factory Company.fromJson(Map<String, dynamic> json) => Company(
    id: (json['id'] as num).toInt(),
    name: json['name']?.toString() ?? 'Your business',
    websiteUrl: json['website_url']?.toString() ?? '',
    createdAt: json['created_at']?.toString(),
  );
}
