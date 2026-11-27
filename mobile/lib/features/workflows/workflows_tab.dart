import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text_styles.dart';
import '../../data/models/workflow.dart';
import '../shared/widgets/empty_state_view.dart';
import 'widgets/workflow_tile.dart';

class WorkflowsTab extends StatelessWidget {
  const WorkflowsTab({
    super.key,
    required this.workflows,
    required this.onRunWorkflow,
  });

  final List<Workflow> workflows;
  final ValueChanged<Workflow> onRunWorkflow;

  @override
  Widget build(BuildContext context) => SliverList(
    delegate: SliverChildListDelegate([
      const Padding(
        padding: EdgeInsets.fromLTRB(AppSpacing.xl, 0, AppSpacing.xl, 18),
        child: Text(
          'Let your GTM playbooks handle repeatable work. Review outputs before anything goes external.',
          style: AppTextStyles.bodyMedium,
        ),
      ),
      if (workflows.isEmpty)
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: AppSpacing.xl),
          child: EmptyStateView(
            icon: Icons.account_tree_outlined,
            title: 'No workflows yet',
            subtitle: 'Set up a playbook in your workspace and run it here.',
          ),
        )
      else
        ...workflows.map(
          (workflow) => Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.xl,
              0,
              AppSpacing.xl,
              11,
            ),
            child: WorkflowTile(
              item: workflow,
              onRun: () => onRunWorkflow(workflow),
              onTap: () => onRunWorkflow(workflow),
            ),
          ),
        ),
    ]),
  );
}
