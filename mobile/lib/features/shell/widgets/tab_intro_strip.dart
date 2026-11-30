import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';

/// Compact contextual intro shown at the top of each bottom-nav tab instead of
/// a redundant oversized page title.
class TabIntroStrip extends StatelessWidget {
  const TabIntroStrip({
    super.key,
    required this.icon,
    required this.label,
    this.iconTint = AppColors.mintTint,
    this.iconColor = AppColors.green,
  });

  final IconData icon;
  final String label;
  final Color iconTint;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 26,
          height: 26,
          decoration: BoxDecoration(
            color: iconTint,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, size: 15, color: iconColor),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.body.copyWith(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: AppColors.muted,
              height: 1.3,
            ),
          ),
        ),
      ],
    );
  }
}
