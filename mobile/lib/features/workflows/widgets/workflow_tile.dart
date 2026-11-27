import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../data/models/workflow.dart';
import '../../shared/widgets/app_surface_card.dart';

class WorkflowTile extends StatelessWidget {
  const WorkflowTile({
    super.key,
    required this.item,
    required this.onRun,
    required this.onTap,
  });

  final Workflow item;
  final VoidCallback onRun;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => AppSurfaceCard(
    onTap: onTap,
    child: Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: AppColors.workflowTint,
            borderRadius: BorderRadius.circular(13),
          ),
          child: const Icon(
            Icons.account_tree_outlined,
            color: AppColors.workflowIcon,
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.tileTitle.copyWith(fontSize: 14),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                item.description,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.small,
              ),
            ],
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        IconButton.filledTonal(
          onPressed: item.enabled ? onRun : null,
          tooltip: 'Run workflow',
          icon: const Icon(Icons.play_arrow_rounded, color: AppColors.green),
        ),
      ],
    ),
  );
}
