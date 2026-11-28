import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/company.dart';
import '../../shared/widgets/pressable_scale.dart';

class CompanyHeroCard extends StatelessWidget {
  const CompanyHeroCard({
    super.key,
    required this.company,
    this.canSwitchCompany = false,
    this.onSwitchTap,
    this.onWebsiteTap,
  });

  final Company? company;
  final bool canSwitchCompany;
  final VoidCallback? onSwitchTap;
  final VoidCallback? onWebsiteTap;

  @override
  Widget build(BuildContext context) {
    final host = Formatters.extractHost(company?.websiteUrl ?? '');

    final card = Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.heroStart, AppColors.heroEnd],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(AppRadius.hero),
        boxShadow: const [
          BoxShadow(
            color: AppColors.heroShadow,
            blurRadius: 20,
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            right: -36,
            top: -36,
            child: Container(
              width: 148,
              height: 148,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.heroMint.withValues(alpha: 0.08),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 6,
                            height: 6,
                            decoration: const BoxDecoration(
                              color: AppColors.heroMint,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 6),
                          const Text(
                            'YOUR FOUNDER WORKSPACE',
                            style: AppTextStyles.heroEyebrow,
                          ),
                        ],
                      ),
                    ),
                    if (canSwitchCompany) ...[
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(AppRadius.pill),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.12),
                          ),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.swap_horiz_rounded,
                              size: 14,
                              color: AppColors.heroMint,
                            ),
                            SizedBox(width: 4),
                            Text(
                              'Switch',
                              style: TextStyle(
                                color: AppColors.heroMint,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  company?.name ?? 'Your business',
                  style: AppTextStyles.heroTitle,
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'A clearer view of what to do next to find, reach, and win your market.',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.8),
                    fontSize: 14,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 16),
                Semantics(
                  link: host.isNotEmpty && onWebsiteTap != null,
                  label: host.isEmpty
                      ? 'No domain configured'
                      : 'Open $host website',
                  child: Material(
                    color: Colors.white.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                      onTap: host.isEmpty ? null : onWebsiteTap,
                      splashColor: Colors.white.withValues(alpha: 0.14),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                          vertical: 9,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(AppRadius.sm),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.08),
                          ),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.language_rounded,
                              size: 15,
                              color: AppColors.heroMint,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                host.isEmpty ? 'No domain configured' : host,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.92),
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                            const Icon(
                              Icons.arrow_outward_rounded,
                              size: 15,
                              color: Colors.white70,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );

    if (!canSwitchCompany || onSwitchTap == null) return card;
    return PressableScale(onTap: onSwitchTap, haptic: true, child: card);
  }
}
