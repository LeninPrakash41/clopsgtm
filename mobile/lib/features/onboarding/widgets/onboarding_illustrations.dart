import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../shared/widgets/app_surface_card.dart';
import '../../shared/widgets/fade_slide_in.dart';
import '../../shared/widgets/status_badge.dart';

/// Slide 1 visual: mirrors the web landing page's "Growth map" live preview card
/// with staggered wave bars, popping chips, and floating AI teammate badge.
class GrowthMapIllustration extends StatelessWidget {
  const GrowthMapIllustration({super.key});

  static const List<double> _barHeights = [
    0.42,
    0.66,
    0.50,
    0.85,
    0.58,
    0.92,
    0.72,
    0.98,
    0.64,
    0.80,
  ];

  @override
  Widget build(BuildContext context) {
    final reduce = AppMotion.reduceMotion(context);

    return Stack(
      clipBehavior: Clip.none,
      children: [
        AppSurfaceCard(
          padding: const EdgeInsets.all(18),
          borderRadius: AppRadius.panel,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: AppColors.green,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.green.withValues(alpha: 0.35),
                          blurRadius: 6,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  const Text(
                    'Market opportunity',
                    style: AppTextStyles.labelBold,
                  ),
                  const Spacer(),
                  const FadeSlideIn(
                    delay: Duration(milliseconds: 120),
                    offsetY: 6,
                    child: StatusBadge(
                      label: 'LIVE WORKSPACE',
                      tone: StatusTone.success,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              const Text('Growth map', style: AppTextStyles.cardTitle),
              const SizedBox(height: 2),
              const Text(
                'Website + market + team context',
                style: AppTextStyles.small,
              ),
              const SizedBox(height: AppSpacing.lg),
              SizedBox(
                height: 58,
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: reduce ? 1 : 0, end: 1),
                  duration: reduce
                      ? Duration.zero
                      : const Duration(milliseconds: 780),
                  curve: AppMotion.standard,
                  builder: (context, t, _) => Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: _barHeights.asMap().entries.map((entry) {
                      final index = entry.key;
                      final start = index * 0.045;
                      final end = (start + 0.55).clamp(0.0, 1.0);
                      final localT = ((t - start) / (end - start)).clamp(
                        0.0,
                        1.0,
                      );
                      final eased = Curves.easeOutBack.transform(localT);

                      return Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 2.5),
                          child: FractionallySizedBox(
                            heightFactor: (entry.value * eased).clamp(
                              0.08,
                              1.0,
                            ),
                            alignment: Alignment.bottomCenter,
                            child: Container(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(4),
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    AppColors.green,
                                    AppColors.green.withValues(alpha: 0.45),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              const Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  FadeSlideIn(
                    delay: Duration(milliseconds: 140),
                    offsetY: 8,
                    child: _MiniChip(
                      icon: Icons.search_rounded,
                      label: 'Market & ICP',
                    ),
                  ),
                  FadeSlideIn(
                    delay: Duration(milliseconds: 210),
                    offsetY: 8,
                    child: _MiniChip(
                      icon: Icons.track_changes_rounded,
                      label: 'Launch plan',
                    ),
                  ),
                  FadeSlideIn(
                    delay: Duration(milliseconds: 280),
                    offsetY: 8,
                    child: _MiniChip(
                      icon: Icons.show_chart_rounded,
                      label: 'Signals',
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        Positioned(
          right: 12,
          bottom: -14,
          child: FadeSlideIn(
            delay: const Duration(milliseconds: 260),
            offsetY: 16,
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: reduce ? 1 : 0.85, end: 1),
              duration: reduce ? Duration.zero : AppMotion.slow,
              curve: AppMotion.emphasized,
              builder: (context, scale, child) =>
                  Transform.scale(scale: scale, child: child),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 11,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: AppColors.ink,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  boxShadow: const [
                    BoxShadow(
                      color: AppColors.heroShadow,
                      blurRadius: 12,
                      offset: Offset(0, 6),
                    ),
                  ],
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.smart_toy_outlined,
                      size: 14,
                      color: AppColors.brandArrow,
                    ),
                    SizedBox(width: 6),
                    Text(
                      '5 AI teammates ready',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Slide 2 visual: connecting market evidence to an actionable GTM launch plan.
class MarketAndPlanIllustration extends StatelessWidget {
  const MarketAndPlanIllustration({super.key});

  @override
  Widget build(BuildContext context) {
    final reduce = AppMotion.reduceMotion(context);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        FadeSlideIn(
          offsetY: 16,
          child: AppSurfaceCard(
            padding: const EdgeInsets.all(16),
            borderRadius: AppRadius.largeCard,
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: AppColors.mintTint,
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                  ),
                  child: const Icon(
                    Icons.explore_outlined,
                    color: AppColors.green,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Website & market research',
                        style: AppTextStyles.tileTitle,
                      ),
                      SizedBox(height: 3),
                      Text(
                        'Assumptions separated from sourced facts',
                        style: AppTextStyles.small,
                      ),
                    ],
                  ),
                ),
                const StatusBadge(label: 'Sourced', tone: StatusTone.success),
              ],
            ),
          ),
        ),
        FadeSlideIn(
          delay: const Duration(milliseconds: 110),
          offsetY: -6,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: reduce ? 1 : 0.7, end: 1),
              duration: reduce ? Duration.zero : AppMotion.medium,
              curve: AppMotion.emphasized,
              builder: (context, scale, child) =>
                  Transform.scale(scale: scale, child: child),
              child: Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: AppColors.mintTint,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AppColors.green.withValues(alpha: 0.2),
                  ),
                ),
                child: const Icon(
                  Icons.arrow_downward_rounded,
                  size: 16,
                  color: AppColors.green,
                ),
              ),
            ),
          ),
        ),
        FadeSlideIn(
          delay: const Duration(milliseconds: 200),
          offsetY: 18,
          child: Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.heroStart, AppColors.heroEnd],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(AppRadius.largeCard),
              boxShadow: const [
                BoxShadow(
                  color: AppColors.heroShadow,
                  blurRadius: 16,
                  offset: Offset(0, 8),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                  ),
                  child: const Icon(
                    Icons.track_changes_rounded,
                    color: AppColors.heroMint,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Focused GTM launch plan',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Positioning · ICP · Channels · Milestones',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.78),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Slide 3 visual: competitor signals feeding repeatable, human-approved workflows.
class CompetitorWorkflowIllustration extends StatelessWidget {
  const CompetitorWorkflowIllustration({super.key});

  @override
  Widget build(BuildContext context) => AppSurfaceCard(
    padding: const EdgeInsets.all(18),
    borderRadius: AppRadius.panel,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const FadeSlideIn(
          delay: Duration(milliseconds: 60),
          offsetY: 10,
          child: _StepPreviewRow(
            number: '01',
            title: 'Shared GTM Playbook',
            subtitle: 'Product facts, ICP & brand voice',
            tone: StatusTone.info,
            badge: 'Context',
          ),
        ),
        const Divider(height: 20, color: AppColors.border),
        const FadeSlideIn(
          delay: Duration(milliseconds: 140),
          offsetY: 10,
          child: _StepPreviewRow(
            number: '02',
            title: 'Competitor Watch',
            subtitle: 'Pricing, launches & market signals',
            tone: StatusTone.warning,
            badge: 'Signals',
          ),
        ),
        const Divider(height: 20, color: AppColors.border),
        const FadeSlideIn(
          delay: Duration(milliseconds: 220),
          offsetY: 10,
          child: _StepPreviewRow(
            number: '03',
            title: 'Repeatable Workflows',
            subtitle: 'Drafts ready for your team to review',
            tone: StatusTone.success,
            badge: 'Approved',
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        FadeSlideIn(
          delay: const Duration(milliseconds: 300),
          offsetY: 8,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.noteSurface,
              borderRadius: BorderRadius.circular(AppRadius.sm),
            ),
            child: const Row(
              children: [
                Icon(
                  Icons.verified_user_outlined,
                  size: 15,
                  color: AppColors.noteText,
                ),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Nothing sends externally without admin approval',
                    style: TextStyle(
                      color: AppColors.noteText,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}

/// Slide 4 visual: Free workspace summary card with staggered checkmark pops.
class FreeWorkspaceIllustration extends StatelessWidget {
  const FreeWorkspaceIllustration({super.key});

  static const List<String> _items = [
    '5 AI teammates ready on day one',
    'Website research & reusable playbooks',
    'Competitor tracking & GTM workflows',
    'No payment details required to start',
  ];

  @override
  Widget build(BuildContext context) => AppSurfaceCard(
    padding: const EdgeInsets.all(18),
    borderRadius: AppRadius.panel,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            const Text('Free Workspace', style: AppTextStyles.cardTitle),
            const Spacer(),
            FadeSlideIn(
              delay: const Duration(milliseconds: 80),
              offsetY: 6,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: AppColors.mintTint,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
                child: const Text(
                  'Free forever',
                  style: TextStyle(
                    color: AppColors.green,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        ..._items.asMap().entries.map(
          (entry) => Padding(
            padding: EdgeInsets.only(
              bottom: entry.key == _items.length - 1 ? 0 : 10,
            ),
            child: FadeSlideIn(
              delay: Duration(milliseconds: 80 + (entry.key * 65)),
              offsetY: 10,
              child: _CheckItem(entry.value, delayMs: 80 + (entry.key * 65)),
            ),
          ),
        ),
      ],
    ),
  );
}

class _MiniChip extends StatelessWidget {
  const _MiniChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
    decoration: BoxDecoration(
      color: AppColors.inputFill,
      borderRadius: BorderRadius.circular(AppRadius.pill),
      border: Border.all(color: AppColors.border),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13, color: AppColors.green),
        const SizedBox(width: 5),
        Text(
          label,
          style: const TextStyle(
            color: AppColors.ink,
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    ),
  );
}

class _StepPreviewRow extends StatelessWidget {
  const _StepPreviewRow({
    required this.number,
    required this.title,
    required this.subtitle,
    required this.tone,
    required this.badge,
  });

  final String number;
  final String title;
  final String subtitle;
  final StatusTone tone;
  final String badge;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Container(
        width: 28,
        height: 28,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: AppColors.mintTint,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          number,
          style: const TextStyle(
            color: AppColors.green,
            fontSize: 11,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      const SizedBox(width: 11),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: AppTextStyles.tileTitle.copyWith(fontSize: 14),
            ),
            const SizedBox(height: 2),
            Text(subtitle, style: AppTextStyles.small),
          ],
        ),
      ),
      const SizedBox(width: AppSpacing.sm),
      StatusBadge(label: badge, tone: tone),
    ],
  );
}

class _CheckItem extends StatelessWidget {
  const _CheckItem(this.label, {required this.delayMs});

  final String label;
  final int delayMs;

  @override
  Widget build(BuildContext context) {
    final reduce = AppMotion.reduceMotion(context);

    return Row(
      children: [
        TweenAnimationBuilder<double>(
          tween: Tween(begin: reduce ? 1 : 0.6, end: 1),
          duration: reduce
              ? Duration.zero
              : Duration(milliseconds: 240 + delayMs),
          curve: AppMotion.emphasized,
          builder: (context, scale, child) =>
              Transform.scale(scale: scale, child: child),
          child: Container(
            width: 20,
            height: 20,
            decoration: const BoxDecoration(
              color: AppColors.mintTint,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.check_rounded,
              size: 13,
              color: AppColors.green,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(child: Text(label, style: AppTextStyles.body)),
      ],
    );
  }
}
