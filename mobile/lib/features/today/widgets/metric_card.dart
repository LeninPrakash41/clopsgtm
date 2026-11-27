import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../shared/widgets/animated_counter.dart';
import '../../shared/widgets/app_surface_card.dart';

class MetricCard extends StatelessWidget {
  const MetricCard({
    super.key,
    required this.title,
    required this.count,
    required this.icon,
    required this.tint,
    this.iconColor = AppColors.green,
    this.subtitle,
    this.onTap,
  });

  final String title;
  final int count;
  final IconData icon;
  final Color tint;
  final Color iconColor;
  final String? subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => AppSurfaceCard(
    onTap: onTap,
    padding: const EdgeInsets.all(AppSpacing.lg),
    borderRadius: AppRadius.metric,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: tint,
                borderRadius: BorderRadius.circular(AppRadius.sm),
              ),
              child: Icon(icon, size: 19, color: iconColor),
            ),
            if (onTap != null) ...[
              const Spacer(),
              const Icon(
                Icons.arrow_forward_ios_rounded,
                size: 12,
                color: AppColors.muted,
              ),
            ],
          ],
        ),
        const SizedBox(height: 14),
        AnimatedCounter(value: count, style: AppTextStyles.metricValue),
        const SizedBox(height: 3),
        Text(
          title,
          style: AppTextStyles.labelBold.copyWith(
            color: AppColors.ink,
            fontSize: 13,
          ),
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 2),
          Text(subtitle!, style: AppTextStyles.small),
        ],
      ],
    ),
  );
}
