import 'package:material_ui/material_ui.dart';

/// Centralized animation durations and curves for consistent motion across the app.
abstract final class AppMotion {
  static const Duration fast = Duration(milliseconds: 150);
  static const Duration normal = Duration(milliseconds: 260);
  static const Duration medium = Duration(milliseconds: 360);
  static const Duration slow = Duration(milliseconds: 520);
  static const Duration staggerStep = Duration(milliseconds: 55);
  static const Duration maxStagger = Duration(milliseconds: 280);

  static const Curve standard = Curves.easeOutCubic;
  static const Curve emphasized = Curves.easeOutBack;
  static const Curve smooth = Curves.easeInOutCubic;

  static Duration staggerFor(int index) {
    final rawMs = index * staggerStep.inMilliseconds;
    final clampedMs = rawMs.clamp(0, maxStagger.inMilliseconds);
    return Duration(milliseconds: clampedMs);
  }

  static bool reduceMotion(BuildContext context) =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false;
}
