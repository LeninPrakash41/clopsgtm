import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/formatters.dart';
import 'app_surface_card.dart';

/// Shared header block for Market Report and Workflow Report screens.
class ReportHeader extends StatelessWidget {
  const ReportHeader({
    super.key,
    required this.title,
    required this.status,
    required this.createdAt,
  });

  final String title;
  final String status;
  final String? createdAt;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(title, style: AppTextStyles.reportTitle),
      const SizedBox(height: AppSpacing.sm),
      Text(
        '${Formatters.titleCase(status)} · ${Formatters.displayDate(createdAt)}',
        style: AppTextStyles.bodyMuted,
      ),
    ],
  );
}

/// Shared card container for a single report section.
class ReportSectionCard extends StatelessWidget {
  const ReportSectionCard({
    super.key,
    required this.title,
    required this.value,
  });

  final String title;
  final dynamic value;

  @override
  Widget build(BuildContext context) => AppSurfaceCard(
    margin: const EdgeInsets.only(top: AppSpacing.md),
    padding: const EdgeInsets.all(18),
    borderRadius: AppRadius.largeCard,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: AppTextStyles.cardTitle),
        const SizedBox(height: 11),
        ReportValueView(value: value),
      ],
    ),
  );
}

/// Recursive renderer for nested maps, lists, and scalar values inside reports.
class ReportValueView extends StatelessWidget {
  const ReportValueView({super.key, required this.value});

  final dynamic value;

  @override
  Widget build(BuildContext context) {
    if (value == null) {
      return const Text('No details yet.', style: AppTextStyles.bodyMuted);
    }
    if (value is Map) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: value.entries
            .map<Widget>(
              (e) => Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      Formatters.humanizeKey(e.key.toString()),
                      style: AppTextStyles.labelBold,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    ReportValueView(value: e.value),
                  ],
                ),
              ),
            )
            .toList(),
      );
    }
    if (value is List) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: value
            .map<Widget>(
              (v) => Padding(
                padding: const EdgeInsets.only(bottom: 9),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(top: 7),
                      child: Icon(
                        Icons.circle,
                        size: 6,
                        color: AppColors.green,
                      ),
                    ),
                    const SizedBox(width: 9),
                    Expanded(child: ReportValueView(value: v)),
                  ],
                ),
              ),
            )
            .toList(),
      );
    }
    return Text(value.toString(), style: AppTextStyles.body);
  }
}
