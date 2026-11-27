import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';

/// Centralized typography tokens used across all mobile screens and widgets.
abstract final class AppTextStyles {
  static const TextStyle displayTitle = TextStyle(
    fontSize: 30,
    height: 1.15,
    fontWeight: FontWeight.w800,
    color: AppColors.ink,
  );

  static const TextStyle pageTitle = TextStyle(
    fontSize: 29,
    fontWeight: FontWeight.w800,
    color: AppColors.ink,
  );

  static const TextStyle reportTitle = TextStyle(
    fontSize: 27,
    fontWeight: FontWeight.w800,
    color: AppColors.ink,
  );

  static const TextStyle metricValue = TextStyle(
    fontSize: 26,
    fontWeight: FontWeight.w800,
    color: AppColors.ink,
  );

  static const TextStyle heroTitle = TextStyle(
    fontSize: 23,
    fontWeight: FontWeight.w800,
    color: Colors.white,
  );

  static const TextStyle brandWordmark = TextStyle(
    color: AppColors.ink,
    fontSize: 19,
    fontWeight: FontWeight.w800,
    letterSpacing: -0.6,
  );

  static const TextStyle brandTag = TextStyle(
    color: AppColors.green,
    fontSize: 12,
    fontWeight: FontWeight.w800,
    letterSpacing: 0.8,
  );

  static const TextStyle sectionHeading = TextStyle(
    fontSize: 18,
    fontWeight: FontWeight.w700,
    color: AppColors.ink,
  );

  static const TextStyle subSectionHeading = TextStyle(
    fontSize: 17,
    fontWeight: FontWeight.w700,
    color: AppColors.ink,
  );

  static const TextStyle cardTitle = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w700,
    color: AppColors.ink,
  );

  static const TextStyle tileTitle = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w700,
    color: AppColors.ink,
  );

  static const TextStyle bodyLead = TextStyle(
    fontSize: 16,
    color: AppColors.muted,
  );

  static const TextStyle bodyMedium = TextStyle(
    fontSize: 15,
    color: AppColors.muted,
    height: 1.45,
  );

  static const TextStyle body = TextStyle(
    fontSize: 14,
    color: AppColors.bodyText,
    height: 1.55,
  );

  static const TextStyle bodyMuted = TextStyle(
    fontSize: 14,
    color: AppColors.muted,
  );

  static const TextStyle caption = TextStyle(
    fontSize: 13,
    color: AppColors.muted,
  );

  static const TextStyle small = TextStyle(
    fontSize: 12,
    color: AppColors.muted,
    height: 1.35,
  );

  static const TextStyle labelBold = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w700,
    color: AppColors.muted,
  );

  static const TextStyle buttonLarge = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w700,
  );

  static const TextStyle heroEyebrow = TextStyle(
    color: AppColors.heroMint,
    fontSize: 10,
    fontWeight: FontWeight.w800,
    letterSpacing: 1,
  );

  static const TextStyle badge = TextStyle(
    fontSize: 11,
    fontWeight: FontWeight.w700,
    letterSpacing: 0.2,
  );

  static const TextStyle errorInline = TextStyle(
    color: AppColors.errorText,
    fontSize: 13,
    fontWeight: FontWeight.w500,
  );
}
