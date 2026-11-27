import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/company.dart';

class CompanyHeroCard extends StatelessWidget {
  const CompanyHeroCard({
    super.key,
    required this.company,
    this.canSwitchCompany = false,
    this.onSwitchTap,
  });

  final Company? company;
  final bool canSwitchCompany;
  final VoidCallback? onSwitchTap;

  @override
  Widget build(BuildContext context) {
    final card = Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.heroStart, AppColors.heroEnd],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(AppRadius.hero),
      ),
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
                child: const Text(
                  'YOUR FOUNDER WORKSPACE',
                  style: AppTextStyles.heroEyebrow,
                ),
              ),
              if (canSwitchCompany) ...[
                const Spacer(),
                const Icon(
                  Icons.swap_horiz_rounded,
                  size: 18,
                  color: AppColors.heroMint,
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
              color: Colors.white.withValues(alpha: 0.78),
              fontSize: 14,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              const Icon(Icons.language, size: 15, color: AppColors.heroMint),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  Formatters.extractHost(company?.websiteUrl ?? ''),
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.85),
                    fontSize: 13,
                  ),
                ),
              ),
              const Icon(Icons.arrow_outward, size: 16, color: Colors.white70),
            ],
          ),
        ],
      ),
    );

    if (!canSwitchCompany || onSwitchTap == null) return card;
    return InkWell(
      onTap: onSwitchTap,
      borderRadius: BorderRadius.circular(AppRadius.hero),
      child: card,
    );
  }
}
