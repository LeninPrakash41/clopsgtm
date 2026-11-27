import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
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
          color: AppColors.green.withValues(alpha: 0.14),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            child: isRunning
                ? const Padding(
                    padding: EdgeInsets.all(11),
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.green,
                    ),
                  )
                : const Icon(Icons.auto_awesome, color: AppColors.green),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isRunning ? 'Analyzing your website…' : 'Understand your market',
                  style: AppTextStyles.tileTitle,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  isRunning
                      ? 'Building a focused market report for your company.'
                      : 'Start with a research report from your website.',
                  style: AppTextStyles.small,
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right, color: AppColors.green),
        ],
      ),
    ),
  );
}
