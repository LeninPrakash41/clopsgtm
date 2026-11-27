import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../shared/widgets/pressable_scale.dart';

class NextStepCard extends StatelessWidget {
  const NextStepCard({
    super.key,
    required this.onTap,
    this.isRunning = false,
  });

  final VoidCallback onTap;
  final bool isRunning;

  @override
  Widget build(BuildContext context) => PressableScale(
    onTap: isRunning ? null : onTap,
    haptic: true,
    child: Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: AppColors.mintSoft,
        borderRadius: BorderRadius.circular(AppRadius.largeCard),
        border: Border.all(
          color: AppColors.green.withValues(alpha: 0.16),
        ),
        boxShadow: const [
          BoxShadow(
            color: AppColors.shadow,
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(color: AppColors.green.withValues(alpha: 0.12)),
            ),
            child: AnimatedSwitcher(
              duration: AppMotion.fast,
              child: isRunning
                  ? const Padding(
                      key: ValueKey('running'),
                      padding: EdgeInsets.all(12),
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.green,
                      ),
                    )
                  : const Icon(
                      Icons.auto_awesome_rounded,
                      key: ValueKey('idle'),
                      color: AppColors.green,
                    ),
            ),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isRunning ? 'IN PROGRESS' : 'RECOMMENDED',
                  style: AppTextStyles.badge.copyWith(
                    color: AppColors.green,
                    fontSize: 10,
                    letterSpacing: 0.8,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  isRunning ? 'Analyzing your website…' : 'Understand your market',
                  style: AppTextStyles.tileTitle,
                ),
                const SizedBox(height: 3),
                Text(
                  isRunning
                      ? 'Building a focused market report for your company.'
                      : 'Start with a research report from your website.',
                  style: AppTextStyles.small,
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppRadius.pill),
            ),
            child: const Icon(
              Icons.chevron_right_rounded,
              color: AppColors.green,
              size: 20,
            ),
          ),
        ],
      ),
    ),
  );
}
