import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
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
  });

  final WorkspaceState workspace;
  final Future<void> Function() onRefresh;
  final VoidCallback onStartResearch;
  final ValueChanged<Workflow> onRunWorkflow;

  Future<void> _showCompanyPicker(
    BuildContext context,
    WidgetRef ref,
    List<Company> companies,
    Company? selected,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.all(AppSpacing.xl),
          children: [
            const Text('Switch workspace', style: AppTextStyles.sectionHeading),
            const SizedBox(height: AppSpacing.md),
            ...companies.map(
              (company) => ListTile(
                leading: const Icon(Icons.business_outlined, color: AppColors.green),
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
      MaterialPageRoute(builder: (_) => ResearchReportScreen(item: item)),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tabs = ref.read(navigationTabProvider.notifier);

    return SliverList(
      delegate: SliverChildListDelegate([
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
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
          child: Row(
            children: [
              Expanded(
                child: MetricCard(
                  title: 'Research reports',
                  value: '${workspace.research.length}',
                  icon: Icons.auto_awesome_rounded,
                  tint: AppColors.mintTint,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: MetricCard(
                  title: 'Ready workflows',
                  value: '${workspace.readyWorkflowsCount}',
                  icon: Icons.bolt_rounded,
                  tint: AppColors.blueTint,
                ),
              ),
            ],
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
          child: NextStepCard(onTap: onStartResearch),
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
          ...workspace.research
              .take(3)
              .map(
                (item) => Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.xl,
                    0,
                    AppSpacing.xl,
                    10,
                  ),
                  child: ResearchTile(
                    item: item,
                    onTap: () => _openReport(context, item),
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
          ...workspace.workflows
              .take(2)
              .map(
                (workflow) => Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.xl,
                    0,
                    AppSpacing.xl,
                    10,
                  ),
                  child: WorkflowTile(
                    item: workflow,
                    onRun: () => onRunWorkflow(workflow),
                    onTap: () => tabs.select(2),
                  ),
                ),
              ),
      ]),
    );
  }
}
