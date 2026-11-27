import 'package:material_ui/material_ui.dart';

import '../../../core/config/app_config.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';

/// Global app logo mark with automatic fallback to the default container badge
/// when [assetPath] is missing or fails to load.
class BrandMark extends StatelessWidget {
  const BrandMark({
    super.key,
    this.compact = false,
    this.showWordmark = true,
    this.size,
    this.assetPath = AppConfig.logoAssetPath,
  });

  final bool compact;
  final bool showWordmark;
  final double? size;
  final String assetPath;

  @override
  Widget build(BuildContext context) {
    final resolvedSize = size ?? (compact ? 31.0 : 44.0);
    final textScale = (compact && size == null) ? 1.0 : resolvedSize / 38.0;
    final radius = BorderRadius.circular(
      resolvedSize >= 56 ? AppRadius.largeCard : AppRadius.sm,
    );

    final mark = ClipRRect(
      borderRadius: radius,
      child: Image.asset(
        assetPath,
        width: resolvedSize,
        height: resolvedSize,
        fit: BoxFit.contain,
        errorBuilder: (context, error, stackTrace) =>
            _DefaultLogoMark(size: resolvedSize, radius: radius),
      ),
    );

    if (!showWordmark) return mark;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        mark,
        SizedBox(width: 10 * textScale),
        Text(
          'clops',
          style: AppTextStyles.brandWordmark.copyWith(
            fontSize: (AppTextStyles.brandWordmark.fontSize ?? 19) * textScale,
          ),
        ),
        SizedBox(width: AppSpacing.xs * textScale),
        Text(
          'GTM',
          style: AppTextStyles.brandTag.copyWith(
            fontSize: (AppTextStyles.brandTag.fontSize ?? 12) * textScale,
          ),
        ),
      ],
    );
  }
}

class _DefaultLogoMark extends StatelessWidget {
  const _DefaultLogoMark({required this.size, required this.radius});

  final double size;
  final BorderRadius radius;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: AppColors.ink,
      borderRadius: radius,
    ),
    child: Icon(
      Icons.north_east_rounded,
      size: size * 0.56,
      color: AppColors.brandArrow,
    ),
  );
}
