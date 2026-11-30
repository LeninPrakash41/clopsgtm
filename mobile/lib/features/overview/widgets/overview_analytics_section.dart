import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/analytics_records.dart';
import '../../../state/workspace_provider.dart';
import '../../shared/widgets/app_surface_card.dart';
import '../../shared/widgets/status_badge.dart';
import '../models/workspace_analytics.dart';

/// Web-parity Analytics section displayed below Workflows on Overview.
class OverviewAnalyticsSection extends StatefulWidget {
  const OverviewAnalyticsSection({
    super.key,
    required this.workspace,
    required this.onNavigateWebView,
  });

  final WorkspaceState workspace;
  final ValueChanged<AnalyticsWebView> onNavigateWebView;

  @override
  State<OverviewAnalyticsSection> createState() =>
      _OverviewAnalyticsSectionState();
}

class _OverviewAnalyticsSectionState extends State<OverviewAnalyticsSection> {
  static const List<int> _periods = [7, 30, 90];

  AnalyticsLens _lens = AnalyticsLens.founder;
  int _periodDays = 30;
  int? _selectedBucket;

  @override
  Widget build(BuildContext context) {
    final analytics = WorkspaceAnalytics.compute(
      workspace: widget.workspace,
      periodDays: _periodDays,
    );
    final companyName = widget.workspace.selectedCompany?.name ?? 'Workspace';
    final selectedBucket =
        _selectedBucket != null &&
            _selectedBucket! >= 0 &&
            _selectedBucket! < analytics.trendBuckets.length
        ? analytics.trendBuckets[_selectedBucket!]
        : null;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Analytics', style: AppTextStyles.sectionHeading),
                    SizedBox(height: 2),
                    Text(
                      'Founder & sales visibility',
                      style: AppTextStyles.caption,
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: _periods.map((days) {
                    final active = days == _periodDays;
                    return InkWell(
                      borderRadius: BorderRadius.circular(8),
                      onTap: () => setState(() {
                        _periodDays = days;
                        _selectedBucket = null;
                      }),
                      child: AnimatedContainer(
                        duration: AppMotion.fast,
                        curve: AppMotion.standard,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: active
                              ? AppColors.mintTint
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '${days}d',
                          style: AppTextStyles.caption.copyWith(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: active ? AppColors.green : AppColors.muted,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          // Lens toggle matching Web: Founder view | Sales view
          Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppRadius.sm),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                _LensTab(
                  label: 'Founder view',
                  selected: _lens == AnalyticsLens.founder,
                  onTap: () => setState(() => _lens = AnalyticsLens.founder),
                ),
                _LensTab(
                  label: 'Sales view',
                  selected: _lens == AnalyticsLens.sales,
                  onTap: () => setState(() => _lens = AnalyticsLens.sales),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          if (_lens == AnalyticsLens.founder) ...[
            _SubHeadingRow(
              title: 'GTM pulse',
              subtitle: 'Workspace health and movement over the selected period.',
              periodDays: _periodDays,
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(
                  child: _AnalyticsKpiCard(
                    label: 'GTM readiness',
                    value: '${analytics.readinessPercent}%',
                    caption:
                        'Based on saved plans, research, and market coverage',
                    icon: Icons.track_changes_rounded,
                    tone: AnalyticsTone.green,
                    onTap: () =>
                        widget.onNavigateWebView(AnalyticsWebView.gtmStrategy),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _AnalyticsKpiCard(
                    label: 'Research reports',
                    value: '${analytics.completedResearchCount}',
                    caption:
                        '${analytics.totalResearchCount} total · ${analytics.recentResearchCount} in this period',
                    icon: Icons.explore_outlined,
                    tone: AnalyticsTone.violet,
                    onTap: () => widget.onNavigateWebView(
                      AnalyticsWebView.marketResearch,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _AnalyticsKpiCard(
                    label: 'Competitor signals',
                    value: '${analytics.recentSignalsCount}',
                    caption:
                        '${analytics.competitorsCount} competitors tracked',
                    icon: Icons.show_chart_rounded,
                    tone: AnalyticsTone.blue,
                    onTap: () => widget.onNavigateWebView(
                      AnalyticsWebView.competitorWatch,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _AnalyticsKpiCard(
                    label: 'Automation success',
                    value: analytics.automationSuccessPercent != null
                        ? '${analytics.automationSuccessPercent}%'
                        : '—',
                    caption:
                        '${analytics.successfulRunsCount} of ${analytics.recentRunsCount} workflow runs completed',
                    icon: Icons.bolt_rounded,
                    tone: AnalyticsTone.amber,
                    onTap: () =>
                        widget.onNavigateWebView(AnalyticsWebView.workflows),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            _ActivityTrendCard(
              analytics: analytics,
              selectedIndex: _selectedBucket,
              selectedBucket: selectedBucket,
              onSelectBucket: (index) => setState(() {
                _selectedBucket = _selectedBucket == index ? null : index;
              }),
            ),
            const SizedBox(height: AppSpacing.md),
            _LaunchFoundationsCard(
              foundations: analytics.foundations,
              onTapTarget: widget.onNavigateWebView,
            ),
            // const SizedBox(height: AppSpacing.md),
            // _FounderPrioritiesCard(
            //   items: analytics.focusItems,
            //   onTapTarget: widget.onNavigateWebView,
            // ),
            const SizedBox(height: AppSpacing.md),
            _SalesSnapshotCard(
              analytics: analytics,
              onTap: () => widget.onNavigateWebView(
                analytics.pendingApprovals.isNotEmpty
                    ? AnalyticsWebView.approvals
                    : AnalyticsWebView.prospecting,
              ),
            ),
          ] else ...[
            _SubHeadingRow(
              title: 'Sales performance',
              subtitle: 'Contact quality and outreach execution for $companyName.',
              periodDays: _periodDays,
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(
                  child: _AnalyticsKpiCard(
                    label: 'Contacts sourced',
                    value: '${analytics.totalLeadsCount}',
                    caption:
                        '${analytics.recentLeadsCount} added in the last $_periodDays days',
                    icon: Icons.people_outline_rounded,
                    tone: AnalyticsTone.blue,
                    onTap: () =>
                        widget.onNavigateWebView(AnalyticsWebView.prospecting),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _AnalyticsKpiCard(
                    label: 'Verified emails',
                    value: '${analytics.verifiedLeadsCount}',
                    caption:
                        '${analytics.totalLeadsCount > 0 ? ((analytics.verifiedLeadsCount / analytics.totalLeadsCount) * 100).round() : 0}% of saved contacts',
                    icon: Icons.mail_outline_rounded,
                    tone: AnalyticsTone.green,
                    onTap: () =>
                        widget.onNavigateWebView(AnalyticsWebView.prospecting),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _AnalyticsKpiCard(
                    label: 'Outreach awaiting review',
                    value: '${analytics.pendingApprovals.length}',
                    caption: 'Approval required before sending',
                    icon: Icons.verified_user_outlined,
                    tone: AnalyticsTone.amber,
                    onTap: () =>
                        widget.onNavigateWebView(AnalyticsWebView.approvals),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _AnalyticsKpiCard(
                    label: 'Emails sent',
                    value: '${analytics.sentInRangeCount}',
                    caption:
                        '\$${(analytics.sentInRangeCount * 0.04).toStringAsFixed(2)} estimated send cost',
                    icon: Icons.send_outlined,
                    tone: AnalyticsTone.violet,
                    onTap: () =>
                        widget.onNavigateWebView(AnalyticsWebView.approvals),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            _ContactJourneyCard(steps: analytics.funnelSteps),
            const SizedBox(height: AppSpacing.md),
            _OutreachQueueCard(
              pending: analytics.pendingApprovals,
              onOpenApprovals: () =>
                  widget.onNavigateWebView(AnalyticsWebView.approvals),
            ),
            const SizedBox(height: AppSpacing.md),
            _RecentContactsCard(
              leads: analytics.recentSortedLeads,
              onOpenProspecting: () =>
                  widget.onNavigateWebView(AnalyticsWebView.prospecting),
            ),
          ],
        ],
      ),
    );
  }
}

Color _toneColor(AnalyticsTone tone) => switch (tone) {
  AnalyticsTone.green => AppColors.green,
  AnalyticsTone.blue => const Color(0xFF5B8AB8),
  AnalyticsTone.violet => const Color(0xFF8068A6),
  AnalyticsTone.amber => AppColors.warningText,
};

Color _toneTint(AnalyticsTone tone) => switch (tone) {
  AnalyticsTone.green => AppColors.mintTint,
  AnalyticsTone.blue => AppColors.blueTint,
  AnalyticsTone.violet => const Color(0xFFF2EFF9),
  AnalyticsTone.amber => AppColors.warningSurface,
};

class _LensTab extends StatelessWidget {
  const _LensTab({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: AnimatedContainer(
          duration: AppMotion.fast,
          curve: AppMotion.standard,
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: selected ? AppColors.mintTint : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: AppTextStyles.caption.copyWith(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: selected ? AppColors.green : AppColors.muted,
            ),
          ),
        ),
      ),
    );
  }
}

class _SubHeadingRow extends StatelessWidget {
  const _SubHeadingRow({
    required this.title,
    required this.subtitle,
    required this.periodDays,
  });

  final String title;
  final String subtitle;
  final int periodDays;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: AppTextStyles.cardTitle.copyWith(fontSize: 15)),
              const SizedBox(height: 2),
              Text(subtitle, style: AppTextStyles.caption),
            ],
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: AppColors.neutralSurface,
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(
            'LAST $periodDays DAYS',
            style: AppTextStyles.caption.copyWith(
              fontSize: 9.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.55,
            ),
          ),
        ),
      ],
    );
  }
}

class _AnalyticsKpiCard extends StatelessWidget {
  const _AnalyticsKpiCard({
    required this.label,
    required this.value,
    required this.caption,
    required this.icon,
    required this.tone,
    this.onTap,
  });

  final String label;
  final String value;
  final String caption;
  final IconData icon;
  final AnalyticsTone tone;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return AppSurfaceCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      borderRadius: AppRadius.largeCard,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: _toneTint(tone),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Icon(icon, size: 17, color: _toneColor(tone)),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.caption.copyWith(
                    fontWeight: FontWeight.w600,
                    color: AppColors.bodyText,
                    height: 1.25,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Text(value, style: AppTextStyles.metricValue.copyWith(fontSize: 23)),
          const SizedBox(height: 3),
          Text(
            caption,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.small.copyWith(fontSize: 11),
          ),
        ],
      ),
    );
  }
}

class _ActivityTrendCard extends StatelessWidget {
  const _ActivityTrendCard({
    required this.analytics,
    required this.selectedIndex,
    required this.selectedBucket,
    required this.onSelectBucket,
  });

  final WorkspaceAnalytics analytics;
  final int? selectedIndex;
  final AnalyticsTrendBucket? selectedBucket;
  final ValueChanged<int> onSelectBucket;

  @override
  Widget build(BuildContext context) {
    return AppSurfaceCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      borderRadius: AppRadius.largeCard,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'WORKSPACE ACTIVITY',
                      style: AppTextStyles.caption.copyWith(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.65,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Progress over time',
                      style: AppTextStyles.cardTitle.copyWith(fontSize: 15),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Saved activity across sales, research, and automation.',
                      style: AppTextStyles.caption.copyWith(fontSize: 11.5),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              StatusBadge(
                label: '${analytics.totalEventsInPeriod} events',
                tone: analytics.totalEventsInPeriod > 0
                    ? StatusTone.success
                    : StatusTone.neutral,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.md,
            runSpacing: AppSpacing.xs,
            children: [
              _LegendDot(
                color: _toneColor(AnalyticsTone.blue),
                label: 'Leads',
              ),
              _LegendDot(
                color: _toneColor(AnalyticsTone.green),
                label: 'Research',
              ),
              const _LegendDot(color: Color(0xFFE4AD59), label: 'Signals'),
              _LegendDot(
                color: _toneColor(AnalyticsTone.violet),
                label: 'Workflows',
              ),
            ],
          ),
          if (selectedBucket != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              '${selectedBucket!.label}: ${selectedBucket!.leads} leads · ${selectedBucket!.research} research · ${selectedBucket!.signals} signals · ${selectedBucket!.automation} runs',
              style: AppTextStyles.caption.copyWith(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: AppColors.ink,
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          SizedBox(
            height: 122,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: analytics.trendBuckets.asMap().entries.map((entry) {
                final idx = entry.key;
                final bucket = entry.value;
                final isSelected = selectedIndex == idx;
                const trackHeight = 94.0;
                final totalRatio = bucket.total == 0
                    ? 0.04
                    : (bucket.total / analytics.maxTrendTotal).clamp(0.12, 1.0);
                final barHeight = trackHeight * totalRatio;

                double segHeight(int count) =>
                    bucket.total == 0 ? 0.0 : barHeight * (count / bucket.total);

                return Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => onSelectBucket(idx),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Container(
                          width: 18,
                          height: trackHeight,
                          decoration: BoxDecoration(
                            color: isSelected
                                ? AppColors.mintSoft
                                : AppColors.neutralSurface,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          alignment: Alignment.bottomCenter,
                          clipBehavior: Clip.antiAlias,
                          child: bucket.total == 0
                              ? Container(
                                  height: 3,
                                  width: double.infinity,
                                  color: AppColors.border,
                                )
                              : Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    if (bucket.automation > 0)
                                      _BarSeg(
                                        height: segHeight(bucket.automation),
                                        color: _toneColor(AnalyticsTone.violet),
                                      ),
                                    if (bucket.signals > 0)
                                      _BarSeg(
                                        height: segHeight(bucket.signals),
                                        color: const Color(0xFFE4AD59),
                                      ),
                                    if (bucket.research > 0)
                                      _BarSeg(
                                        height: segHeight(bucket.research),
                                        color: _toneColor(AnalyticsTone.green),
                                      ),
                                    if (bucket.leads > 0)
                                      _BarSeg(
                                        height: segHeight(bucket.leads),
                                        color: _toneColor(AnalyticsTone.blue),
                                      ),
                                  ],
                                ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          bucket.label,
                          maxLines: 1,
                          overflow: TextOverflow.fade,
                          softWrap: false,
                          style: AppTextStyles.caption.copyWith(
                            fontSize: 9.5,
                            fontWeight: isSelected
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: isSelected ? AppColors.ink : AppColors.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          const Divider(height: 1, thickness: 1, color: AppColors.border),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Events are grouped evenly across the selected period.',
            style: AppTextStyles.caption.copyWith(fontSize: 11),
          ),
        ],
      ),
    );
  }
}

class _BarSeg extends StatelessWidget {
  const _BarSeg({required this.height, required this.color});

  final double height;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: AppMotion.medium,
      curve: AppMotion.standard,
      width: double.infinity,
      height: math.max(2.0, height),
      color: color,
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 5),
        Text(label, style: AppTextStyles.caption.copyWith(fontSize: 11)),
      ],
    );
  }
}

class _LaunchFoundationsCard extends StatelessWidget {
  const _LaunchFoundationsCard({
    required this.foundations,
    required this.onTapTarget,
  });

  final List<AnalyticsFoundationItem> foundations;
  final ValueChanged<AnalyticsWebView> onTapTarget;

  @override
  Widget build(BuildContext context) {
    return AppSurfaceCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      borderRadius: AppRadius.largeCard,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'LAUNCH FOUNDATIONS',
            style: AppTextStyles.caption.copyWith(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.65,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            'What’s in place',
            style: AppTextStyles.cardTitle.copyWith(fontSize: 15),
          ),
          const SizedBox(height: AppSpacing.md),
          ...foundations.asMap().entries.map((entry) {
            final item = entry.value;
            final isLast = entry.key == foundations.length - 1;
            return Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : AppSpacing.md),
              child: InkWell(
                borderRadius: BorderRadius.circular(AppRadius.sm),
                onTap: () => onTapTarget(item.target),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            item.label,
                            style: AppTextStyles.tileTitle.copyWith(
                              fontSize: 13,
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Flexible(
                          child: Text(
                            item.detail,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.right,
                            style: AppTextStyles.caption.copyWith(fontSize: 11),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                      child: Container(
                        height: 6,
                        width: double.infinity,
                        color: AppColors.neutralSurface,
                        alignment: Alignment.centerLeft,
                        child: AnimatedFractionallySizedBox(
                          duration: AppMotion.medium,
                          curve: AppMotion.standard,
                          widthFactor: (item.percent / 100).clamp(0.0, 1.0),
                          child: Container(
                            height: 6,
                            decoration: BoxDecoration(
                              color: _toneColor(item.tone),
                              borderRadius: BorderRadius.circular(
                                AppRadius.pill,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
          const SizedBox(height: AppSpacing.md),
          Text(
            'Coverage indicators describe saved workspace data; they are not revenue forecasts.',
            style: AppTextStyles.caption.copyWith(fontSize: 11),
          ),
        ],
      ),
    );
  }
}

/*
class _FounderPrioritiesCard extends StatelessWidget {
  const _FounderPrioritiesCard({
    required this.items,
    required this.onTapTarget,
  });

  final List<AnalyticsPriorityItem> items;
  final ValueChanged<AnalyticsWebView> onTapTarget;

  @override
  Widget build(BuildContext context) {
    return AppSurfaceCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      borderRadius: AppRadius.largeCard,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'FOUNDER PRIORITIES',
            style: AppTextStyles.caption.copyWith(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.65,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            'Suggested next moves',
            style: AppTextStyles.cardTitle.copyWith(fontSize: 15),
          ),
          const SizedBox(height: AppSpacing.sm),
          if (items.isEmpty)
            Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: AppColors.mintTint,
                borderRadius: BorderRadius.circular(AppRadius.sm),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.check_rounded,
                    color: AppColors.green,
                    size: 18,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      'Your core GTM foundations are represented. Keep monitoring market signals and launch execution.',
                      style: AppTextStyles.small.copyWith(
                        color: AppColors.noteText,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            )
          else
            ...items.asMap().entries.map((entry) {
              final item = entry.value;
              final isLast = entry.key == items.length - 1;
              return Column(
                children: [
                  InkWell(
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                    onTap: () => onTapTarget(item.target),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Row(
                        children: [
                          Container(
                            width: 30,
                            height: 30,
                            decoration: BoxDecoration(
                              color: _toneTint(item.tone),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Icon(
                              Icons.arrow_forward_rounded,
                              size: 16,
                              color: _toneColor(item.tone),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item.title,
                                  style: AppTextStyles.tileTitle.copyWith(
                                    fontSize: 13.5,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  item.detail,
                                  style: AppTextStyles.caption.copyWith(
                                    fontSize: 11.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          const Icon(
                            Icons.chevron_right_rounded,
                            size: 18,
                            color: AppColors.muted,
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (!isLast)
                    const Divider(
                      height: 1,
                      thickness: 1,
                      color: AppColors.border,
                    ),
                ],
              );
            }),
        ],
      ),
    );
  }
}
*/

class _SalesSnapshotCard extends StatelessWidget {
  const _SalesSnapshotCard({required this.analytics, required this.onTap});

  final WorkspaceAnalytics analytics;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AppSurfaceCard(
      onTap: onTap,
      padding: const EdgeInsets.all(AppSpacing.lg),
      borderRadius: AppRadius.largeCard,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'SALES SNAPSHOT',
            style: AppTextStyles.caption.copyWith(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.65,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            'Outreach readiness',
            style: AppTextStyles.cardTitle.copyWith(fontSize: 15),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              _SnapshotStat(
                value: '${analytics.totalLeadsCount}',
                label: 'contacts sourced',
              ),
              const SizedBox(width: 8),
              _SnapshotStat(
                value: '${analytics.eligibleLeadsCount}',
                label: 'ready for outreach',
              ),
              const SizedBox(width: 8),
              _SnapshotStat(
                value: '${analytics.pendingApprovals.length}',
                label: 'awaiting approval',
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SnapshotStat extends StatelessWidget {
  const _SnapshotStat({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 6),
        decoration: BoxDecoration(
          color: AppColors.canvas,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: AppTextStyles.sectionHeading.copyWith(fontSize: 19),
            ),
            const SizedBox(height: 3),
            Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.caption.copyWith(fontSize: 10.5),
            ),
          ],
        ),
      ),
    );
  }
}

class _ContactJourneyCard extends StatelessWidget {
  const _ContactJourneyCard({required this.steps});

  final List<AnalyticsFunnelStep> steps;

  @override
  Widget build(BuildContext context) {
    return AppSurfaceCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      borderRadius: AppRadius.largeCard,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'CONTACT JOURNEY',
            style: AppTextStyles.caption.copyWith(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.65,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            'From prospect to sent',
            style: AppTextStyles.cardTitle.copyWith(fontSize: 15),
          ),
          const SizedBox(height: AppSpacing.md),
          ...steps.asMap().entries.map((entry) {
            final step = entry.value;
            final isLast = entry.key == steps.length - 1;
            return Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      _LegendDot(
                        color: _toneColor(step.tone),
                        label: step.name,
                      ),
                      const Spacer(),
                      Text(
                        '${step.value}',
                        style: AppTextStyles.tileTitle.copyWith(fontSize: 13),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                    child: Container(
                      height: 8,
                      width: double.infinity,
                      color: AppColors.neutralSurface,
                      alignment: Alignment.centerLeft,
                      child: AnimatedFractionallySizedBox(
                        duration: AppMotion.medium,
                        curve: AppMotion.standard,
                        widthFactor: step.widthRatio,
                        child: Container(
                          height: 8,
                          decoration: BoxDecoration(
                            color: _toneColor(step.tone),
                            borderRadius: BorderRadius.circular(
                              AppRadius.pill,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    step.percentOfSourced != null
                        ? '${step.hint} · ${step.percentOfSourced}% of sourced'
                        : step.hint,
                    style: AppTextStyles.caption.copyWith(fontSize: 11),
                  ),
                ],
              ),
            );
          }),
          const SizedBox(height: AppSpacing.md),
          Text(
            'Reply rates, meetings, and closed revenue are not connected yet, so they are not included here.',
            style: AppTextStyles.caption.copyWith(fontSize: 11),
          ),
        ],
      ),
    );
  }
}

class _OutreachQueueCard extends StatelessWidget {
  const _OutreachQueueCard({
    required this.pending,
    required this.onOpenApprovals,
  });

  final List<ExecutionApprovalSummary> pending;
  final VoidCallback onOpenApprovals;

  @override
  Widget build(BuildContext context) {
    return AppSurfaceCard(
      onTap: onOpenApprovals,
      padding: const EdgeInsets.all(AppSpacing.lg),
      borderRadius: AppRadius.largeCard,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'OUTREACH QUEUE',
                      style: AppTextStyles.caption.copyWith(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.65,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Needs review',
                      style: AppTextStyles.cardTitle.copyWith(fontSize: 15),
                    ),
                  ],
                ),
              ),
              StatusBadge(
                label: '${pending.length}',
                tone: pending.isNotEmpty
                    ? StatusTone.warning
                    : StatusTone.neutral,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          if (pending.isEmpty)
            Text(
              'No outreach is waiting for review.',
              style: AppTextStyles.small,
            )
          else
            ...pending.take(5).map((row) {
              final to = row.payload?['to']?.toString() ?? 'Prospect email';
              final subject =
                  row.payload?['subject']?.toString() ?? 'Email draft';
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  children: [
                    Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        color: AppColors.warningSurface,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(
                        Icons.mail_outline_rounded,
                        size: 14,
                        color: AppColors.warningText,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            to,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.tileTitle.copyWith(
                              fontSize: 12.5,
                            ),
                          ),
                          Text(
                            '$subject · ${Formatters.displayDate(row.createdAt)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.caption.copyWith(fontSize: 11),
                          ),
                        ],
                      ),
                    ),
                    const StatusBadge(
                      label: 'Pending',
                      tone: StatusTone.warning,
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }
}

class _RecentContactsCard extends StatelessWidget {
  const _RecentContactsCard({
    required this.leads,
    required this.onOpenProspecting,
  });

  final List<AnalyticsLead> leads;
  final VoidCallback onOpenProspecting;

  @override
  Widget build(BuildContext context) {
    return AppSurfaceCard(
      onTap: onOpenProspecting,
      padding: const EdgeInsets.all(AppSpacing.lg),
      borderRadius: AppRadius.largeCard,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'RECENT CONTACTS',
            style: AppTextStyles.caption.copyWith(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.65,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            'Sales team activity',
            style: AppTextStyles.cardTitle.copyWith(fontSize: 15),
          ),
          const SizedBox(height: AppSpacing.sm),
          if (leads.isEmpty)
            Text(
              'No contacts saved yet. Source your first prospects to start measuring sales activity.',
              style: AppTextStyles.small,
            )
          else
            ...leads.asMap().entries.map((entry) {
              final lead = entry.value;
              final isLast = entry.key == leads.length - 1;
              final ok =
                  !lead.suppressed && WorkspaceAnalytics.isEmailVerified(lead);
              return Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 7),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                lead.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTextStyles.tileTitle.copyWith(
                                  fontSize: 13,
                                ),
                              ),
                              Text(
                                '${lead.accountName ?? '—'} · ${lead.title ?? lead.email ?? 'Contact'}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTextStyles.caption.copyWith(
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        StatusBadge(
                          label: lead.suppressed
                              ? 'Suppressed'
                              : WorkspaceAnalytics.humanizeStatus(
                                  lead.emailStatus,
                                ),
                          tone: ok ? StatusTone.success : StatusTone.warning,
                          showDot: true,
                        ),
                      ],
                    ),
                  ),
                  if (!isLast)
                    const Divider(
                      height: 1,
                      thickness: 1,
                      color: AppColors.border,
                    ),
                ],
              );
            }),
        ],
      ),
    );
  }
}
