class ReportSourceLink {
  const ReportSourceLink({required this.title, required this.url});

  final String title;
  final String url;
}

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

  /// Primary markdown report content matching Web (`findings.analysis || findings.summary`).
  String? get primaryAnalysisText {
    final map = findings;
    if (map == null) return null;
    final analysis = map['analysis']?.toString().trim() ?? '';
    if (analysis.isNotEmpty) return analysis;
    final summary = map['summary']?.toString().trim() ?? '';
    if (summary.isNotEmpty) return summary;
    return null;
  }

  bool get isPmfReport =>
      findings?['report_type']?.toString() == 'product_market_fit' &&
      findings?['structured_report'] is Map;

  Map<String, dynamic>? get pmfStructuredReport {
    final raw = findings?['structured_report'];
    if (raw is Map) return Map<String, dynamic>.from(raw);
    return null;
  }

  List<ReportSourceLink> get parsedSources {
    final raw = findings?['sources'];
    if (raw is! List) return const [];
    final links = <ReportSourceLink>[];
    for (final entry in raw) {
      if (entry is Map) {
        final url = entry['url']?.toString().trim() ?? '';
        if (url.isEmpty) continue;
        final title = entry['title']?.toString().trim() ?? '';
        links.add(
          ReportSourceLink(title: title.isEmpty ? url : title, url: url),
        );
      } else if (entry is String && entry.trim().isNotEmpty) {
        final url = entry.trim();
        links.add(ReportSourceLink(title: url, url: url));
      }
    }
    return links;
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
