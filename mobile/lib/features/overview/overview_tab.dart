import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/navigation/app_page_route.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/external_links.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/company.dart';
import '../../data/models/research_run.dart';
import '../../data/models/workflow.dart';
import '../../state/workspace_provider.dart';
import '../research/research_report_screen.dart';
import '../research/widgets/research_tile.dart';
import '../settings/company_workspaces_screen.dart';
import '../settings/widgets/company_form_dialog.dart';
import '../shared/widgets/app_snackbar.dart';
import '../shared/widgets/empty_state_view.dart';
import '../shared/widgets/fade_slide_in.dart';
import '../shared/widgets/section_header.dart';
import '../workflows/widgets/workflow_tile.dart';
import 'models/workspace_analytics.dart';
import 'widgets/company_hero_card.dart';
import 'widgets/metric_card.dart';
import 'widgets/next_step_card.dart';
import 'widgets/overview_analytics_section.dart';

class OverviewTab extends ConsumerWidget {
  const OverviewTab({
    super.key,
    required this.workspace,
    required this.onRefresh,
    required this.onStartResearch,
    required this.onRunWorkflow,
    this.isResearchRunning = false,
    this.runningWorkflowId,
  });

  final WorkspaceState workspace;
  final Future<void> Function() onRefresh;
  final VoidCallback onStartResearch;
  final ValueChanged<Workflow> onRunWorkflow;
  final bool isResearchRunning;
  final int? runningWorkflowId;

  Future<void> _showCompanyPicker(
    BuildContext context,
    WidgetRef ref,
    List<Company> companies,
    Company? selected,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: AppColors.surface,
      builder: (sheetContext) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xl,
            0,
            AppSpacing.xl,
            AppSpacing.xl,
          ),
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Switch workspace',
                    style: AppTextStyles.sectionHeading,
                  ),
                ),
                TextButton(
                  onPressed: () {
                    Navigator.pop(sheetContext);
                    Navigator.push(
                      context,
                      AppPageRoute(
                        builder: (_) => const CompanyWorkspacesScreen(),
                      ),
                    );
                  },
                  child: const Text('Manage'),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            const Text(
              'Choose which company workspace to inspect.',
              style: AppTextStyles.caption,
            ),
            const SizedBox(height: AppSpacing.lg),
            ...companies.map((company) {
              final isSelected = company.id == selected?.id;
              return Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: Material(
                  color: isSelected
                      ? AppColors.mintTint.withValues(alpha: 0.65)
                      : AppColors.canvas,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    onTap: () {
                      ref
                          .read(workspaceProvider.notifier)
                          .selectCompany(company.id);
                      Navigator.pop(sheetContext);
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                        vertical: AppSpacing.md,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(AppRadius.md),
                        border: Border.all(
                          color: isSelected
                              ? AppColors.green.withValues(alpha: 0.35)
                              : AppColors.border,
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? AppColors.surface
                                  : AppColors.mintTint,
                              borderRadius: BorderRadius.circular(AppRadius.sm),
                            ),
                            child: const Icon(
                              Icons.business_outlined,
                              color: AppColors.green,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  company.name,
                                  style: AppTextStyles.tileTitle.copyWith(
                                    fontSize: 14,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  Formatters.extractHost(company.websiteUrl),
                                  style: AppTextStyles.small,
                                ),
                              ],
                            ),
                          ),
                          if (isSelected)
                            const Icon(
                              Icons.check_circle_rounded,
                              color: AppColors.green,
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }),
            const SizedBox(height: AppSpacing.sm),
            OutlinedButton.icon(
              onPressed: () async {
                Navigator.pop(sheetContext);
                final created = await CompanyFormDialog.show(context);
                if (created != null && context.mounted) {
                  showAppSnackBar(context, 'Company workspace created.');
                }
              },
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Add company'),
            ),
          ],
        ),
      ),
    );
  }

  void _openReport(BuildContext context, ResearchRun item) {
    Navigator.push(
      context,
      AppPageRoute(builder: (_) => ResearchReportScreen(item: item)),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tabs = ref.read(navigationTabProvider.notifier);

    return SliverList(
      delegate: SliverChildListDelegate([
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
          child: FadeSlideIn(
            child: CompanyHeroCard(
              company: workspace.selectedCompany,
              canSwitchCompany: workspace.companies.length > 1,
              onSwitchTap: () => _showCompanyPicker(
                context,
                ref,
                workspace.companies,
                workspace.selectedCompany,
              ),
              onWebsiteTap: workspace.selectedCompany == null
                  ? null
                  : () => openExternalWebsite(
                      context,
                      workspace.selectedCompany!.websiteUrl,
                    ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xl,
            22,
            AppSpacing.xl,
            10,
          ),
          child: SectionHeader(
            title: 'Your GTM at a glance',
            actionLabel: 'Refresh',
            onAction: onRefresh,
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
          child: FadeSlideIn(
            delay: AppMotion.staggerFor(1),
            child: Row(
              children: [
                Expanded(
                  child: MetricCard(
                    title: 'Research reports',
                    subtitle: 'Market insights',
                    count: workspace.research.length,
                    icon: Icons.auto_awesome_rounded,
                    tint: AppColors.mintTint,
                    iconColor: AppColors.green,
                    onTap: () => tabs.select(1),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: MetricCard(
                    title: 'Ready workflows',
                    subtitle: 'Playbooks',
                    count: workspace.readyWorkflowsCount,
                    icon: Icons.bolt_rounded,
                    tint: AppColors.blueTint,
                    iconColor: AppColors.workflowIcon,
                    onTap: () => tabs.select(2),
                  ),
                ),
              ],
            ),
          ),
        ),
        const Padding(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.xl,
            AppSpacing.xxl,
            AppSpacing.xl,
            10,
          ),
          child: SectionHeader(title: 'A good next step'),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
          child: FadeSlideIn(
            delay: AppMotion.staggerFor(2),
            child: NextStepCard(
              onTap: onStartResearch,
              isRunning: isResearchRunning,
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xl,
            AppSpacing.xxl,
            AppSpacing.xl,
            10,
          ),
          child: SectionHeader(
            title: 'Recent research',
            count: workspace.research.length,
            actionLabel: 'See all',
            onAction: () => tabs.select(1),
          ),
        ),
        if (workspace.research.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: AppSpacing.xl),
            child: EmptyInlineCard(
              text: 'Your first market report will show up here.',
            ),
          )
        else
          ...workspace.research.take(3).toList().asMap().entries.map(
                (entry) => Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.xl,
                    0,
                    AppSpacing.xl,
                    10,
                  ),
                  child: FadeSlideIn(
                    delay: AppMotion.staggerFor(entry.key + 3),
                    child: ResearchTile(
                      item: entry.value,
                      onTap: () => _openReport(context, entry.value),
                    ),
                  ),
                ),
              ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xl,
            22,
            AppSpacing.xl,
            10,
          ),
          child: SectionHeader(
            title: 'Workflows',
            count: workspace.workflows.length,
            actionLabel: 'View all',
            onAction: () => tabs.select(2),
          ),
        ),
        if (workspace.workflows.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: AppSpacing.xl),
            child: EmptyInlineCard(
              text:
                  'Create a workflow in the web app to automate your GTM tasks.',
            ),
          )
        else
          ...workspace.workflows.take(2).toList().asMap().entries.map(
                (entry) => Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.xl,
                    0,
                    AppSpacing.xl,
                    10,
                  ),
                  child: FadeSlideIn(
                    delay: AppMotion.staggerFor(entry.key + 4),
                    child: WorkflowTile(
                      item: entry.value,
                      isRunning: runningWorkflowId == entry.value.id,
                      onRun: () => onRunWorkflow(entry.value),
                      onTap: () => tabs.select(2),
                    ),
                  ),
                ),
              ),
        const SizedBox(height: AppSpacing.xxl),
        FadeSlideIn(
          delay: AppMotion.staggerFor(5),
          child: OverviewAnalyticsSection(
            workspace: workspace,
            onNavigateWebView: (view) {
              switch (view) {
                case AnalyticsWebView.marketResearch:
                  tabs.select(1);
                case AnalyticsWebView.workflows:
                  tabs.select(2);
                case AnalyticsWebView.gtmStrategy:
                case AnalyticsWebView.competitorWatch:
                case AnalyticsWebView.prospecting:
                case AnalyticsWebView.approvals:
                case AnalyticsWebView.gtmExecution:
                  showAppSnackBar(
                    context,
                    'Open ${view.label} in the web app to manage records.',
                  );
              }
            },
          ),
        ),
      ]),
    );
  }
}
