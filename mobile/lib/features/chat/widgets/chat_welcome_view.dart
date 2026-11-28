import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../shared/widgets/app_surface_card.dart';
import '../../shared/widgets/fade_slide_in.dart';
import '../../shared/widgets/pressable_scale.dart';

class ChatWelcomeView extends StatelessWidget {
  const ChatWelcomeView({super.key, required this.onSelectSuggestion});

  static const List<String> suggestions = [
    'Draft a launch plan for our product',
    'Run market research on our website',
    'Summarize our competitor signals',
  ];

  final ValueChanged<String> onSelectSuggestion;

  @override
  Widget build(BuildContext context) {
    return FadeSlideIn(
      child: AppSurfaceCard(
        padding: const EdgeInsets.all(AppSpacing.xl),
        borderRadius: AppRadius.hero,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: AppColors.mintTint,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: AppColors.green.withValues(alpha: 0.14),
                  ),
                ),
                child: const Icon(
                  Icons.auto_awesome_rounded,
                  color: AppColors.green,
                  size: 24,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            const Text(
              'What are you working through?',
              style: AppTextStyles.sectionHeading,
            ),
            const SizedBox(height: AppSpacing.xs),
            const Text(
              'Ask a GTM question, or ask me to draft a plan, run research, or review competitor signals.',
              style: AppTextStyles.bodyMedium,
            ),
            const SizedBox(height: AppSpacing.lg),
            ...suggestions.asMap().entries.map((entry) {
              return Padding(
                padding: EdgeInsets.only(
                  bottom: entry.key == suggestions.length - 1 ? 0 : AppSpacing.sm,
                ),
                child: FadeSlideIn(
                  delay: AppMotion.staggerFor(entry.key + 1),
                  child: PressableScale(
                    scaleOnly: true,
                    haptic: true,
                    child: Material(
                      color: AppColors.canvas,
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(AppRadius.md),
                        onTap: () => onSelectSuggestion(entry.value),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.md,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(AppRadius.md),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  entry.value,
                                  style: AppTextStyles.body.copyWith(
                                    color: AppColors.ink,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              const Icon(
                                Icons.arrow_forward_rounded,
                                size: 16,
                                color: AppColors.green,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}
