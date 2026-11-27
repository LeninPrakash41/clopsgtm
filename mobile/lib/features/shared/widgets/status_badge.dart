import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';

enum StatusTone { success, warning, error, info, neutral }

/// Compact semantic status pill used across research, workflows, and settings.
class StatusBadge extends StatelessWidget {
  const StatusBadge({
    super.key,
    required this.label,
    required this.tone,
    this.showDot = false,
  });

  final String label;
  final StatusTone tone;
  final bool showDot;

  static StatusTone toneForStatus(String status) {
    switch (status.toLowerCase()) {
      case 'completed':
      case 'active':
      case 'connected':
        return StatusTone.success;
      case 'running':
      case 'queued':
      case 'daily':
      case 'weekly':
        return StatusTone.warning;
      case 'failed':
      case 'error':
        return StatusTone.error;
      default:
        return StatusTone.neutral;
    }
  }

  @override
  Widget build(BuildContext context) {
    final (Color bg, Color fg) = switch (tone) {
      StatusTone.success => (AppColors.mintTint, AppColors.green),
      StatusTone.warning => (AppColors.warningSurface, AppColors.warningText),
      StatusTone.error => (AppColors.errorSurface, AppColors.errorText),
      StatusTone.info => (AppColors.blueTint, AppColors.workflowIcon),
      StatusTone.neutral => (AppColors.neutralSurface, AppColors.muted),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showDot) ...[
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                color: fg,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(color: fg.withValues(alpha: 0.4), blurRadius: 4),
                ],
              ),
            ),
            const SizedBox(width: 5),
          ],
          Text(label, style: AppTextStyles.badge.copyWith(color: fg)),
        ],
      ),
    );
  }
}
