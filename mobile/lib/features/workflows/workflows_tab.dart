import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text_styles.dart';
import '../../data/models/company.dart';
import '../../data/models/workflow.dart';
import '../shared/widgets/app_surface_card.dart';
import '../shared/widgets/empty_state_view.dart';
import '../shared/widgets/fade_slide_in.dart';
import '../shared/widgets/section_header.dart';
import '../shared/widgets/status_badge.dart';
import 'widgets/workflow_tile.dart';

class WorkflowsTab extends StatelessWidget {
  const WorkflowsTab({
    super.key,
    this.company,
    required this.workflows,
    required this.onRunWorkflow,
    this.runningWorkflowId,
  });

  final Company? company;
  final List<Workflow> workflows;
  final ValueChanged<Workflow> onRunWorkflow;
  final int? runningWorkflowId;

  @override
  Widget build(BuildContext context) {
    final readyCount = workflows.where((w) => w.enabled).length;

    return SliverList(
      delegate: SliverChildListDelegate([
        FadeSlideIn(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
            child: AppSurfaceCard(
              padding: const EdgeInsets.all(18),
              borderRadius: AppRadius.panel,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: AppColors.workflowTint,
                          borderRadius: BorderRadius.circular(AppRadius.sm),
                        ),
                        child: const Icon(
                          Icons.account_tree_rounded,
                          color: AppColors.workflowIcon,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              company?.name ?? 'GTM playbooks',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTextStyles.tileTitle.copyWith(
                                fontSize: 15,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${workflows.length} configured',
                              style: AppTextStyles.small,
                            ),
                          ],
                        ),
                      ),
                      StatusBadge(
                        label: '$readyCount active',
                        tone: readyCount > 0
                            ? StatusTone.success
                            : StatusTone.neutral,
                        showDot: readyCount > 0,
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  const Text(
                    'Let your GTM playbooks handle repeatable work and inspect every step output.',
                    style: AppTextStyles.bodyMedium,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.noteSurface,
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.shield_outlined,
                          size: 16,
                          color: AppColors.noteText,
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Text(
                            'Review outputs before anything goes external.',
                            style: AppTextStyles.small.copyWith(
                              color: AppColors.noteText,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.xxl),
        if (workflows.isEmpty)
          const FadeSlideIn(
            delay: Duration(milliseconds: 80),
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: AppSpacing.xl),
              child: EmptyStateView(
                icon: Icons.account_tree_outlined,
                title: 'No workflows yet',
                subtitle: 'Set up a playbook in your workspace and run it here.',
              ),
            ),
          )
        else ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.xl,
              0,
              AppSpacing.xl,
              AppSpacing.md,
            ),
            child: SectionHeader(
              title: 'Your playbooks',
              count: workflows.length,
            ),
          ),
          ...workflows.asMap().entries.map(
            (entry) => Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.xl,
                0,
                AppSpacing.xl,
                11,
              ),
              child: FadeSlideIn(
                delay: AppMotion.staggerFor(entry.key + 1),
                child: WorkflowTile(
                  item: entry.value,
                  isRunning: runningWorkflowId == entry.value.id,
                  onRun: () => onRunWorkflow(entry.value),
                  onTap: () => onRunWorkflow(entry.value),
                ),
              ),
            ),
          ),
        ],
      ]),
    );
  }
}
