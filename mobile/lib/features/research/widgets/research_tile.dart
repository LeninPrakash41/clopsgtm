import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/research_run.dart';
import '../../shared/widgets/app_surface_card.dart';

class ResearchTile extends StatelessWidget {
  const ResearchTile({super.key, required this.item, required this.onTap});

  final ResearchRun item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => AppSurfaceCard(
    onTap: onTap,
    child: Row(
      children: [
        const Icon(Icons.auto_awesome_outlined, color: AppColors.green),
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
              const SizedBox(height: 5),
              Text(
                '${Formatters.titleCase(item.status)} · ${Formatters.displayDate(item.createdAt)}',
                style: AppTextStyles.small,
              ),
            ],
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        const Icon(Icons.chevron_right, color: AppColors.muted),
      ],
    ),
  );
}
