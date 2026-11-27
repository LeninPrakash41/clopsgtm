import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/navigation/app_page_route.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/company.dart';
import '../../data/models/research_run.dart';
import '../../data/models/workflow.dart';
import '../../state/workspace_provider.dart';
import '../research/research_report_screen.dart';
import '../research/widgets/research_tile.dart';
import '../shared/widgets/empty_state_view.dart';
import '../shared/widgets/fade_slide_in.dart';
import '../shared/widgets/section_header.dart';
import '../workflows/widgets/workflow_tile.dart';
import 'widgets/company_hero_card.dart';
import 'widgets/metric_card.dart';
import 'widgets/next_step_card.dart';

class TodayTab extends ConsumerWidget {
  const TodayTab({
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
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xl,
            0,
            AppSpacing.xl,
            AppSpacing.xl,
          ),
          children: [
            const Text('Switch workspace', style: AppTextStyles.sectionHeading),
            const SizedBox(height: AppSpacing.md),
            ...companies.map(
              (company) => ListTile(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                ),
                leading: const Icon(
                  Icons.business_outlined,
                  color: AppColors.green,
                ),
                title: Text(company.name),
                subtitle: Text(Formatters.extractHost(company.websiteUrl)),
                trailing: company.id == selected?.id
                    ? const Icon(Icons.check_circle, color: AppColors.green)
                    : null,
                onTap: () {
                  ref.read(workspaceProvider.notifier).selectCompany(company.id);
                  Navigator.pop(context);
                },
              ),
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
                    count: workspace.research.length,
                    icon: Icons.auto_awesome_rounded,
                    tint: AppColors.mintTint,
                    onTap: () => tabs.select(1),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: MetricCard(
                    title: 'Ready workflows',
                    count: workspace.readyWorkflowsCount,
                    icon: Icons.bolt_rounded,
                    tint: AppColors.blueTint,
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
      ]),
    );
  }
}
