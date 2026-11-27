import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import 'brand_mark.dart';
import 'fade_slide_in.dart';

class LoadingView extends StatelessWidget {
  const LoadingView({super.key, this.showBrand = false});

  final bool showBrand;

  @override
  Widget build(BuildContext context) {
    if (!showBrand) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.green),
      );
    }
    return Center(
      child: FadeSlideIn(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: const [
            BrandMark(),
            SizedBox(height: AppSpacing.xxl),
            SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                color: AppColors.green,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Clean skeleton placeholder layout shown while workspace data loads.
class WorkspaceSkeleton extends StatelessWidget {
  const WorkspaceSkeleton({super.key});

  Widget _box({required double height, double radius = AppRadius.card}) =>
      Container(
        height: height,
        decoration: BoxDecoration(
          color: AppColors.neutralSurface,
          borderRadius: BorderRadius.circular(radius),
        ),
      );

  @override
  Widget build(BuildContext context) => SliverPadding(
    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
    sliver: SliverList(
      delegate: SliverChildListDelegate([
        FadeSlideIn(child: _box(height: 158, radius: AppRadius.hero)),
        const SizedBox(height: AppSpacing.xl),
        FadeSlideIn(
          delay: const Duration(milliseconds: 60),
          child: Row(
            children: [
              Expanded(child: _box(height: 118, radius: AppRadius.metric)),
              const SizedBox(width: 10),
              Expanded(child: _box(height: 118, radius: AppRadius.metric)),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        FadeSlideIn(
          delay: const Duration(milliseconds: 120),
          child: _box(height: 76, radius: AppRadius.largeCard),
        ),
        const SizedBox(height: AppSpacing.md),
        FadeSlideIn(
          delay: const Duration(milliseconds: 170),
          child: _box(height: 76, radius: AppRadius.largeCard),
        ),
      ]),
    ),
  );
}
