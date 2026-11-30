import 'dart:math' as math;

import '../../../data/models/analytics_records.dart';
import '../../../state/workspace_provider.dart';

enum AnalyticsLens { founder, sales }

enum AnalyticsWebView {
  marketResearch('Market research'),
  gtmStrategy('GTM strategy'),
  competitorWatch('Competitor watch'),
  prospecting('Prospecting'),
  workflows('Workflows'),
  approvals('Approvals'),
  gtmExecution('GTM execution');

  const AnalyticsWebView(this.label);
  final String label;
}

class AnalyticsTrendBucket {
  const AnalyticsTrendBucket({
    required this.label,
    required this.leads,
    required this.research,
    required this.signals,
    required this.automation,
  });

  final String label;
  final int leads;
  final int research;
  final int signals;
  final int automation;

  int get total => leads + research + signals + automation;
}

enum AnalyticsTone { green, blue, violet, amber }

class AnalyticsFoundationItem {
  const AnalyticsFoundationItem({
    required this.label,
    required this.detail,
    required this.percent,
    required this.tone,
    required this.target,
  });

  final String label;
  final String detail;
  final double percent;
  final AnalyticsTone tone;
  final AnalyticsWebView target;
}

class AnalyticsPriorityItem {
  const AnalyticsPriorityItem({
    required this.title,
    required this.detail,
    required this.tone,
    required this.target,
  });

  final String title;
  final String detail;
  final AnalyticsTone tone;
  final AnalyticsWebView target;
}

class AnalyticsFunnelStep {
  const AnalyticsFunnelStep({
    required this.name,
    required this.hint,
    required this.value,
    required this.tone,
    required this.widthRatio,
    this.percentOfSourced,
  });

  final String name;
  final String hint;
  final int value;
  final AnalyticsTone tone;
  final double widthRatio;
  final int? percentOfSourced;
}

/// Exact 1:1 mobile computation mirror of Web `AnalyticsView` (`app/page.tsx`).
class WorkspaceAnalytics {
  const WorkspaceAnalytics({
    required this.periodDays,
    required this.readinessPercent,
    required this.completedResearchCount,
    required this.totalResearchCount,
    required this.recentResearchCount,
    required this.competitorsCount,
    required this.totalSignalsCount,
    required this.recentSignalsCount,
    required this.recentRunsCount,
    required this.successfulRunsCount,
    required this.automationSuccessPercent,
    required this.recentLeadsCount,
    required this.totalEventsInPeriod,
    required this.trendBuckets,
    required this.maxTrendTotal,
    required this.foundations,
    required this.focusItems,
    required this.totalLeadsCount,
    required this.verifiedLeadsCount,
    required this.eligibleLeadsCount,
    required this.pendingApprovals,
    required this.sentInRangeCount,
    required this.funnelSteps,
    required this.recentSortedLeads,
  });

  final int periodDays;
  final int readinessPercent;
  final int completedResearchCount;
  final int totalResearchCount;
  final int recentResearchCount;
  final int competitorsCount;
  final int totalSignalsCount;
  final int recentSignalsCount;
  final int recentRunsCount;
  final int successfulRunsCount;
  final int? automationSuccessPercent;
  final int recentLeadsCount;
  final int totalEventsInPeriod;
  final List<AnalyticsTrendBucket> trendBuckets;
  final int maxTrendTotal;
  final List<AnalyticsFoundationItem> foundations;
  final List<AnalyticsPriorityItem> focusItems;

  // Sales snapshot & Sales view
  final int totalLeadsCount;
  final int verifiedLeadsCount;
  final int eligibleLeadsCount;
  final List<ExecutionApprovalSummary> pendingApprovals;
  final int sentInRangeCount;
  final List<AnalyticsFunnelStep> funnelSteps;
  final List<AnalyticsLead> recentSortedLeads;

  static const List<String> _shortMonths = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  static int? _parseMs(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    final dt = DateTime.tryParse(raw);
    return dt?.toLocal().millisecondsSinceEpoch;
  }

  static String _shortDateLabel(DateTime dt) =>
      '${_shortMonths[dt.month - 1]} ${dt.day}';

  static bool isEmailVerified(AnalyticsLead lead) {
    final s = lead.emailStatus.toLowerCase();
    return s == 'verified' || s == 'valid';
  }

  static String humanizeStatus(String value) {
    final normalized = (value.isEmpty ? 'unknown' : value).replaceAll('_', ' ');
    return '${normalized[0].toUpperCase()}${normalized.substring(1)}';
  }

  factory WorkspaceAnalytics.compute({
    required WorkspaceState workspace,
    int periodDays = 30,
    DateTime? now,
  }) {
    final reference = (now ?? DateTime.now()).toLocal();
    final nowMs = reference.millisecondsSinceEpoch;
    final spanMs = periodDays * Duration.millisecondsPerDay;
    final startMs = nowMs - spanMs;

    bool inRange(String? raw) {
      final ms = _parseMs(raw);
      return ms != null && ms >= startMs;
    }

    final research = workspace.research;
    final plans = workspace.plans;
    final competitors = workspace.competitors;
    final signals = workspace.signals;
    final workflows = workspace.workflows;
    final allRuns = workspace.workflowRuns;
    final artifacts = workspace.artifacts;
    final leads = workspace.leads;
    final companyId = workspace.selectedCompany?.id;
    final approvals = companyId == null
        ? workspace.approvals
        : workspace.approvals
              .where((row) => row.companyId == companyId)
              .toList(growable: false);

    final completedResearch = research
        .where((row) => row.status == 'completed')
        .toList(growable: false);

    // Exact Web formula (`app/page.tsx` line 299)
    final readiness = math.min(
      100,
      plans.length * 12 +
          competitors.length * 8 +
          completedResearch.length * 12,
    );

    final verified = leads.where(isEmailVerified).toList(growable: false);
    final eligible = leads
        .where((row) => !row.suppressed && isEmailVerified(row))
        .toList(growable: false);

    final emailApprovals = approvals
        .where((row) => row.action == 'email_send')
        .toList(growable: false);
    final pending = emailApprovals
        .where((row) => row.status == 'pending')
        .toList(growable: false);
    final sent = emailApprovals
        .where((row) => row.status == 'sent')
        .toList(growable: false);

    final openArtifacts = artifacts
        .where(
          (row) => !const {
            'completed',
            'closed',
            'done',
          }.contains(row.status.toLowerCase()),
        )
        .toList(growable: false);

    final recentSignals = signals
        .where((row) => inRange(row.observedAt))
        .toList(growable: false);
    final recentLeads = leads
        .where((row) => inRange(row.createdAt))
        .toList(growable: false);
    final recentResearch = research
        .where((row) => inRange(row.createdAt))
        .toList(growable: false);
    final recentRuns = allRuns
        .where((row) => inRange(row.createdAt))
        .toList(growable: false);
    final successfulRuns = recentRuns
        .where((row) => row.status == 'completed')
        .toList(growable: false);
    final sentInRange = sent
        .where((row) => inRange(row.executedAt ?? row.createdAt))
        .toList(growable: false);

    final automationSuccessPercent = recentRuns.isEmpty
        ? null
        : ((successfulRuns.length / recentRuns.length) * 100).round();

    // 8 buckets matching Web `trend` (`app/page.tsx` lines 537-549)
    const count = 8;
    final bucketSpan = spanMs / count;
    final leadBins = List<int>.filled(count, 0);
    final researchBins = List<int>.filled(count, 0);
    final signalBins = List<int>.filled(count, 0);
    final autoBins = List<int>.filled(count, 0);

    void addEvent(String? rawAt, List<int> bins) {
      final at = _parseMs(rawAt);
      if (at == null || at < startMs) return;
      final ix = math.min(count - 1, ((at - startMs) / bucketSpan).floor());
      if (ix >= 0) bins[ix]++;
    }

    for (final row in leads) {
      addEvent(row.createdAt, leadBins);
    }
    for (final row in research) {
      addEvent(row.createdAt, researchBins);
    }
    for (final row in signals) {
      addEvent(row.observedAt, signalBins);
    }
    for (final row in allRuns) {
      addEvent(row.createdAt, autoBins);
    }

    final trendBuckets = List<AnalyticsTrendBucket>.generate(count, (i) {
      final dt = DateTime.fromMillisecondsSinceEpoch(
        (startMs + (i + 0.5) * bucketSpan).round(),
      );
      return AnalyticsTrendBucket(
        label: _shortDateLabel(dt),
        leads: leadBins[i],
        research: researchBins[i],
        signals: signalBins[i],
        automation: autoBins[i],
      );
    }, growable: false);

    var maxTrend = 1;
    for (final b in trendBuckets) {
      if (b.total > maxTrend) maxTrend = b.total;
    }

    // Exact 5 Launch Foundations (`app/page.tsx` lines 574-578)
    final activeWorkflowsCount = workflows.where((row) => row.enabled).length;
    final foundations = <AnalyticsFoundationItem>[
      AnalyticsFoundationItem(
        label: 'Market evidence',
        detail: '${completedResearch.length} completed reports',
        percent: completedResearch.isNotEmpty ? 100 : 0,
        tone: AnalyticsTone.violet,
        target: AnalyticsWebView.marketResearch,
      ),
      AnalyticsFoundationItem(
        label: 'GTM strategy',
        detail:
            '${plans.length} saved ${plans.length == 1 ? 'plan' : 'plans'}',
        percent: plans.isNotEmpty ? 100 : 0,
        tone: AnalyticsTone.green,
        target: AnalyticsWebView.gtmStrategy,
      ),
      AnalyticsFoundationItem(
        label: 'Competitive coverage',
        detail:
            '${competitors.length} competitors · ${signals.length} total signals',
        percent: math.min(100, (competitors.length / 3) * 100),
        tone: AnalyticsTone.blue,
        target: AnalyticsWebView.competitorWatch,
      ),
      AnalyticsFoundationItem(
        label: 'Sales-ready contacts',
        detail: '${eligible.length} verified and eligible',
        percent: leads.isNotEmpty ? (eligible.length / leads.length) * 100 : 0,
        tone: AnalyticsTone.amber,
        target: AnalyticsWebView.prospecting,
      ),
      AnalyticsFoundationItem(
        label: 'Execution system',
        detail:
            '$activeWorkflowsCount active workflows · ${openArtifacts.length} open initiatives',
        percent: workflows.any((row) => row.enabled) || artifacts.isNotEmpty
            ? 100
            : 0,
        tone: AnalyticsTone.green,
        target: AnalyticsWebView.gtmExecution,
      ),
    ];

    // Exact Founder Priorities (`app/page.tsx` lines 550-556)
    final focusItems = <AnalyticsPriorityItem>[
      if (pending.isNotEmpty)
        AnalyticsPriorityItem(
          title:
              '${pending.length} outreach ${pending.length == 1 ? 'approval' : 'approvals'} waiting',
          detail: 'Review the message before it is sent.',
          tone: AnalyticsTone.amber,
          target: AnalyticsWebView.approvals,
        ),
      if (leads.length > eligible.length)
        AnalyticsPriorityItem(
          title: '${leads.length - eligible.length} contacts need attention',
          detail: 'Check verification and suppression status before outreach.',
          tone: AnalyticsTone.blue,
          target: AnalyticsWebView.prospecting,
        ),
      if (completedResearch.isEmpty)
        const AnalyticsPriorityItem(
          title: 'Build your market baseline',
          detail: 'Run website research to ground the launch plan in evidence.',
          tone: AnalyticsTone.violet,
          target: AnalyticsWebView.marketResearch,
        ),
      if (competitors.isEmpty)
        const AnalyticsPriorityItem(
          title: 'Add competitors to your watchlist',
          detail: 'Track positioning and market changes over time.',
          tone: AnalyticsTone.green,
          target: AnalyticsWebView.competitorWatch,
        ),
      if (plans.isEmpty)
        const AnalyticsPriorityItem(
          title: 'Turn research into a focused plan',
          detail: 'Capture your audience, positioning, and launch goal.',
          tone: AnalyticsTone.green,
          target: AnalyticsWebView.gtmStrategy,
        ),
    ].take(4).toList(growable: false);

    // Exact Contact Journey Funnel (`app/page.tsx` lines 531-536 & 590)
    final funnelRaw = [
      (
        'Contacts sourced',
        leads.length,
        AnalyticsTone.green,
        'Saved in this company workspace',
      ),
      (
        'Email verified',
        verified.length,
        AnalyticsTone.blue,
        'Verified or valid address',
      ),
      (
        'Outreach eligible',
        eligible.length,
        AnalyticsTone.violet,
        'Verified and not suppressed',
      ),
      (
        'Email sent',
        sent.length,
        AnalyticsTone.amber,
        'Accepted by the connected email provider',
      ),
    ];
    final funnelSteps = List<AnalyticsFunnelStep>.generate(funnelRaw.length, (
      index,
    ) {
      final item = funnelRaw[index];
      final countVal = item.$2;
      final widthRatio = leads.isEmpty
          ? 0.0
          : math.max(countVal > 0 ? 0.08 : 0.0, countVal / leads.length);
      final pct = (index > 0 && leads.isNotEmpty)
          ? ((countVal / leads.length) * 100).round()
          : null;
      return AnalyticsFunnelStep(
        name: item.$1,
        value: countVal,
        tone: item.$3,
        hint: item.$4,
        widthRatio: widthRatio.clamp(0.0, 1.0),
        percentOfSourced: pct,
      );
    }, growable: false);

    final sortedLeads = [...leads]
      ..sort((a, b) => (_parseMs(b.createdAt) ?? 0) - (_parseMs(a.createdAt) ?? 0));

    return WorkspaceAnalytics(
      periodDays: periodDays,
      readinessPercent: readiness,
      completedResearchCount: completedResearch.length,
      totalResearchCount: research.length,
      recentResearchCount: recentResearch.length,
      competitorsCount: competitors.length,
      totalSignalsCount: signals.length,
      recentSignalsCount: recentSignals.length,
      recentRunsCount: recentRuns.length,
      successfulRunsCount: successfulRuns.length,
      automationSuccessPercent: automationSuccessPercent,
      recentLeadsCount: recentLeads.length,
      totalEventsInPeriod:
          recentLeads.length +
          recentResearch.length +
          recentSignals.length +
          recentRuns.length,
      trendBuckets: trendBuckets,
      maxTrendTotal: maxTrend,
      foundations: foundations,
      focusItems: focusItems,
      totalLeadsCount: leads.length,
      verifiedLeadsCount: verified.length,
      eligibleLeadsCount: eligible.length,
      pendingApprovals: pending,
      sentInRangeCount: sentInRange.length,
      funnelSteps: funnelSteps,
      recentSortedLeads: sortedLeads.take(7).toList(growable: false),
    );
  }
}
