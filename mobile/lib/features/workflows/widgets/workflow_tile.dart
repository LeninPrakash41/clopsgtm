import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/workflow.dart';
import '../../shared/widgets/app_surface_card.dart';
import '../../shared/widgets/status_badge.dart';

class WorkflowTile extends StatelessWidget {
  const WorkflowTile({
    super.key,
    required this.item,
    required this.onRun,
    required this.onTap,
    this.isRunning = false,
  });

  final Workflow item;
  final VoidCallback onRun;
  final VoidCallback onTap;
  final bool isRunning;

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
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  StatusBadge(
                    label: Formatters.titleCase(item.trigger),
                    tone: item.trigger == 'manual'
                        ? StatusTone.info
                        : StatusTone.warning,
                  ),
                  if (!item.enabled)
                    const StatusBadge(
                      label: 'Paused',
                      tone: StatusTone.neutral,
                    ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        IconButton.filledTonal(
          onPressed: (item.enabled && !isRunning) ? onRun : null,
          tooltip: isRunning ? 'Running workflow' : 'Run workflow',
          icon: AnimatedSwitcher(
            duration: AppMotion.fast,
            child: isRunning
                ? const SizedBox(
                    key: ValueKey('running'),
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.green,
                    ),
                  )
                : const Icon(
                    Icons.play_arrow_rounded,
                    key: ValueKey('play'),
                    color: AppColors.green,
                  ),
          ),
        ),
      ],
    ),
  );
}
