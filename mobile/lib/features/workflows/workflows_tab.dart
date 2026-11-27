import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_motion.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text_styles.dart';
import '../../data/models/workflow.dart';
import '../shared/widgets/empty_state_view.dart';
import '../shared/widgets/fade_slide_in.dart';
import 'widgets/workflow_tile.dart';

class WorkflowsTab extends StatelessWidget {
  const WorkflowsTab({
    super.key,
    required this.workflows,
    required this.onRunWorkflow,
    this.runningWorkflowId,
  });

  final List<Workflow> workflows;
  final ValueChanged<Workflow> onRunWorkflow;
  final int? runningWorkflowId;

  @override
  Widget build(BuildContext context) => SliverList(
    delegate: SliverChildListDelegate([
      const FadeSlideIn(
        child: Padding(
          padding: EdgeInsets.fromLTRB(AppSpacing.xl, 0, AppSpacing.xl, 18),
          child: Text(
            'Let your GTM playbooks handle repeatable work. Review outputs before anything goes external.',
            style: AppTextStyles.bodyMedium,
          ),
        ),
      ),
      if (workflows.isEmpty)
        const FadeSlideIn(
          delay: Duration(milliseconds: 60),
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: AppSpacing.xl),
            child: EmptyStateView(
              icon: Icons.account_tree_outlined,
              title: 'No workflows yet',
              subtitle: 'Set up a playbook in your workspace and run it here.',
            ),
          ),
        )
      else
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
    ]),
  );
}
