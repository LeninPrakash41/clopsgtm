import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/formatters.dart';
import 'app_snackbar.dart';
import 'app_surface_card.dart';
import 'fade_slide_in.dart';
import 'markdown_report_body.dart';
import 'status_badge.dart';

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
  Widget build(BuildContext context) => FadeSlideIn(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            StatusBadge(
              label: Formatters.titleCase(status),
              tone: StatusBadge.toneForStatus(status),
              showDot: true,
            ),
            const SizedBox(width: AppSpacing.sm),
            Text(
              Formatters.displayDate(createdAt),
              style: AppTextStyles.caption,
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        Text(title, style: AppTextStyles.reportTitle),
      ],
    ),
  );
}

/// Shared card container for a single report section with quick copy action.
class ReportSectionCard extends StatelessWidget {
  const ReportSectionCard({
    super.key,
    required this.title,
    required this.value,
    this.index = 0,
  });

  final String title;
  final dynamic value;
  final int index;

  String _plainText(dynamic raw) {
    if (raw == null) return '';
    if (raw is Map) {
      return raw.entries
          .map((e) => '${Formatters.humanizeKey(e.key.toString())}: ${_plainText(e.value)}')
          .join('\n');
    }
    if (raw is List) {
      return raw.map((e) => '• ${_plainText(e)}').join('\n');
    }
    return MarkdownReportBody.toPlainText(raw.toString());
  }

  @override
  Widget build(BuildContext context) {
    final textToCopy = _plainText(value);

    return FadeSlideIn(
      delay: AppMotion.staggerFor(index + 1),
      child: AppSurfaceCard(
        margin: const EdgeInsets.only(top: AppSpacing.md),
        padding: const EdgeInsets.all(18),
        borderRadius: AppRadius.largeCard,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 4,
                  height: 18,
                  decoration: BoxDecoration(
                    color: AppColors.green,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(child: Text(title, style: AppTextStyles.cardTitle)),
                if (textToCopy.isNotEmpty)
                  IconButton(
                    tooltip: 'Copy section',
                    visualDensity: VisualDensity.compact,
                    onPressed: () async {
                      await Clipboard.setData(
                        ClipboardData(text: '$title\n\n$textToCopy'),
                      );
                      if (context.mounted) {
                        showAppSnackBar(context, '$title copied.');
                      }
                    },
                    icon: const Icon(
                      Icons.copy_rounded,
                      size: 17,
                      color: AppColors.muted,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 11),
            ReportValueView(value: value),
          ],
        ),
      ),
    );
  }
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
    return MarkdownReportBody(markdown: value.toString());
  }
}
