import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/workflow.dart';
import '../../shared/widgets/app_surface_card.dart';
import '../../shared/widgets/pressable_scale.dart';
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
  Widget build(BuildContext context) {
    final canRun = item.enabled && !isRunning;

    return AppSurfaceCard(
      onTap: item.enabled ? onTap : null,
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: item.enabled
                  ? AppColors.workflowTint
                  : AppColors.neutralSurface,
              borderRadius: BorderRadius.circular(13),
              border: Border.all(
                color:
                    (item.enabled ? AppColors.workflowIcon : AppColors.muted)
                        .withValues(alpha: 0.12),
              ),
            ),
            child: Icon(
              Icons.account_tree_outlined,
              color: item.enabled ? AppColors.workflowIcon : AppColors.muted,
              size: 20,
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
                  style: AppTextStyles.tileTitle.copyWith(
                    fontSize: 14,
                    color: item.enabled ? AppColors.ink : AppColors.muted,
                  ),
                ),
                if (item.description.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    item.description,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.small,
                  ),
                ],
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
                    StatusBadge(
                      label: item.enabled ? 'Ready' : 'Paused',
                      tone: item.enabled
                          ? StatusTone.success
                          : StatusTone.neutral,
                      showDot: item.enabled,
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          PressableScale(
            scaleOnly: true,
            haptic: true,
            child: IconButton.filledTonal(
              style: IconButton.styleFrom(
                backgroundColor: item.enabled
                    ? AppColors.mintTint
                    : AppColors.neutralSurface,
                foregroundColor: item.enabled
                    ? AppColors.green
                    : AppColors.muted,
                disabledBackgroundColor: AppColors.neutralSurface,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                ),
              ),
              onPressed: canRun ? onRun : null,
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
                    : Icon(
                        Icons.play_arrow_rounded,
                        key: const ValueKey('play'),
                        color: item.enabled ? AppColors.green : AppColors.muted,
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
