import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import 'pressable_scale.dart';

/// Reusable white bordered card surface with subtle elevation, ripple, and tap scale.
class AppSurfaceCard extends StatelessWidget {
  const AppSurfaceCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(15),
    this.borderRadius = AppRadius.card,
    this.margin,
    this.elevated = true,
  });

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final EdgeInsetsGeometry? margin;
  final bool elevated;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(borderRadius);
    final decoration = BoxDecoration(
      color: AppColors.surface,
      borderRadius: radius,
      border: Border.all(color: AppColors.border),
      boxShadow: elevated
          ? const [
              BoxShadow(
                color: AppColors.shadow,
                blurRadius: 12,
                offset: Offset(0, 4),
              ),
            ]
          : null,
    );

    final Widget card = onTap == null
        ? Container(
            clipBehavior: Clip.antiAlias,
            padding: padding,
            decoration: decoration,
            child: child,
          )
        : PressableScale(
            scaleOnly: true,
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: radius,
                boxShadow: decoration.boxShadow,
              ),
              child: Material(
                color: Colors.transparent,
                borderRadius: radius,
                child: Ink(
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: radius,
                    border: Border.all(color: AppColors.border),
                  ),
                  child: InkWell(
                    onTap: onTap,
                    borderRadius: radius,
                    child: Padding(padding: padding, child: child),
                  ),
                ),
              ),
            ),
          );

    if (margin == null) return card;
    return Padding(padding: margin!, child: card);
  }
}
