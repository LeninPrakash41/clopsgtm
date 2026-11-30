/// GTM plan summary record consumed by Web-parity workspace analytics.
class GtmPlanSummary {
  const GtmPlanSummary({required this.id, required this.status});

  final int id;
  final String status;

  factory GtmPlanSummary.fromJson(Map<String, dynamic> json) => GtmPlanSummary(
    id: (json['id'] as num?)?.toInt() ?? 0,
    status: json['status']?.toString() ?? 'draft',
  );
}

class CompetitorSummary {
  const CompetitorSummary({required this.id, required this.name});

  final int id;
  final String name;

  factory CompetitorSummary.fromJson(Map<String, dynamic> json) =>
      CompetitorSummary(
        id: (json['id'] as num?)?.toInt() ?? 0,
        name: json['name']?.toString() ?? 'Competitor',
      );
}

class MarketSignalSummary {
  const MarketSignalSummary({required this.id, this.observedAt});

  final int id;
  final String? observedAt;

  factory MarketSignalSummary.fromJson(Map<String, dynamic> json) =>
      MarketSignalSummary(
        id: (json['id'] as num?)?.toInt() ?? 0,
        observedAt: json['observed_at']?.toString(),
      );
}

class GtmArtifactSummary {
  const GtmArtifactSummary({required this.id, required this.status});

  final int id;
  final String status;

  factory GtmArtifactSummary.fromJson(Map<String, dynamic> json) =>
      GtmArtifactSummary(
        id: (json['id'] as num?)?.toInt() ?? 0,
        status: json['status']?.toString() ?? 'planned',
      );
}

class AnalyticsLead {
  const AnalyticsLead({
    required this.id,
    required this.name,
    this.title,
    this.email,
    this.accountName,
    required this.emailStatus,
    required this.suppressed,
    required this.source,
    this.createdAt,
  });

  final int id;
  final String name;
  final String? title;
  final String? email;
  final String? accountName;
  final String emailStatus;
  final bool suppressed;
  final String source;
  final String? createdAt;

  factory AnalyticsLead.fromJson(Map<String, dynamic> json) => AnalyticsLead(
    id: (json['id'] as num?)?.toInt() ?? 0,
    name: json['name']?.toString() ?? 'Contact',
    title: json['title']?.toString(),
    email: json['email']?.toString(),
    accountName: json['account_name']?.toString(),
    emailStatus: json['email_status']?.toString() ?? 'unknown',
    suppressed: json['suppressed'] == true,
    source: json['source']?.toString() ?? 'unknown',
    createdAt: json['created_at']?.toString(),
  );
}

class ExecutionApprovalSummary {
  const ExecutionApprovalSummary({
    required this.id,
    required this.companyId,
    required this.action,
    required this.status,
    this.payload,
    this.createdAt,
    this.executedAt,
  });

  final int id;
  final int companyId;
  final String action;
  final String status;
  final Map<String, dynamic>? payload;
  final String? createdAt;
  final String? executedAt;

  factory ExecutionApprovalSummary.fromJson(Map<String, dynamic> json) =>
      ExecutionApprovalSummary(
        id: (json['id'] as num?)?.toInt() ?? 0,
        companyId: (json['company_id'] as num?)?.toInt() ?? 0,
        action: json['action']?.toString() ?? '',
        status: json['status']?.toString() ?? 'pending',
        payload: json['payload'] is Map
            ? Map<String, dynamic>.from(json['payload'] as Map)
            : null,
        createdAt: json['created_at']?.toString(),
        executedAt: json['executed_at']?.toString(),
      );
}
