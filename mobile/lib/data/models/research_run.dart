class ResearchRun {
  const ResearchRun({
    required this.id,
    required this.companyId,
    required this.status,
    required this.sourceUrl,
    this.findings,
    this.createdAt,
  });

  final int id;
  final int companyId;
  final String status;
  final String sourceUrl;
  final Map<String, dynamic>? findings;
  final String? createdAt;

  String get displayTitle {
    final map = findings;
    if (map != null) {
      final candidate = map['title'] ?? map['focus'];
      if (candidate != null && candidate.toString().trim().isNotEmpty) {
        return candidate.toString();
      }
    }
    return 'Market research report';
  }

  List<MapEntry<String, dynamic>> get sectionEntries {
    final map = findings;
    if (map == null) return const [];
    return map.entries
        .where((e) => !const {'title', 'focus', 'sources'}.contains(e.key))
        .toList(growable: false);
  }

  dynamic get sources => findings?['sources'];

  factory ResearchRun.fromJson(Map<String, dynamic> json) => ResearchRun(
    id: (json['id'] as num).toInt(),
    companyId: (json['company_id'] as num?)?.toInt() ?? 0,
    status: json['status']?.toString() ?? 'queued',
    sourceUrl: json['source_url']?.toString() ?? '',
    findings: json['findings'] is Map
        ? Map<String, dynamic>.from(json['findings'] as Map)
        : null,
    createdAt: json['created_at']?.toString(),
  );
}
