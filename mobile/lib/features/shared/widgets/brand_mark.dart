import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';

/// Clops GTM logo mark with wordmark.
class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.compact = false});

  final bool compact;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: compact ? 31 : 38,
        height: compact ? 31 : 38,
        decoration: BoxDecoration(
          color: AppColors.ink,
          borderRadius: BorderRadius.circular(AppRadius.sm),
        ),
        child: Icon(
          Icons.north_east_rounded,
          size: compact ? 18 : 22,
          color: AppColors.brandArrow,
        ),
      ),
      const SizedBox(width: 10),
      const Text('clops', style: AppTextStyles.brandWordmark),
      const SizedBox(width: AppSpacing.xs),
      const Text('GTM', style: AppTextStyles.brandTag),
    ],
  );
}
