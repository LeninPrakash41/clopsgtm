import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';

class NextStepCard extends StatelessWidget {
  const NextStepCard({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(AppRadius.largeCard),
    child: Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: AppColors.mintSoft,
        borderRadius: BorderRadius.circular(AppRadius.largeCard),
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
            child: const Icon(Icons.auto_awesome, color: AppColors.green),
          ),
          const SizedBox(width: 13),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Understand your market',
                  style: AppTextStyles.tileTitle,
                ),
                SizedBox(height: AppSpacing.xs),
                Text(
                  'Start with a research report from your website.',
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
