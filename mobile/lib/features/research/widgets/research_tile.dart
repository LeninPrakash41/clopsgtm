import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/research_run.dart';
import '../../shared/widgets/app_surface_card.dart';
import '../../shared/widgets/status_badge.dart';

class ResearchTile extends StatelessWidget {
  const ResearchTile({super.key, required this.item, required this.onTap});

  final ResearchRun item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final host = Formatters.extractHost(item.sourceUrl);
    final date = Formatters.displayDate(item.createdAt);

    return AppSurfaceCard(
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: AppColors.mintTint,
              borderRadius: BorderRadius.circular(13),
              border: Border.all(
                color: AppColors.green.withValues(alpha: 0.12),
              ),
            ),
            child: const Icon(
              Icons.auto_awesome_rounded,
              color: AppColors.green,
              size: 20,
            ),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.displayTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.tileTitle.copyWith(fontSize: 14),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.xs,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    StatusBadge(
                      label: Formatters.titleCase(item.status),
                      tone: StatusBadge.toneForStatus(item.status),
                    ),
                    if (host.isNotEmpty || date.isNotEmpty)
                      Text(
                        host.isEmpty ? date : '$host · $date',
                        style: AppTextStyles.small,
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          const Icon(Icons.chevron_right_rounded, color: AppColors.muted),
        ],
      ),
    );
  }
}
