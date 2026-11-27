import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_motion.dart';

/// Smoothly interpolates integer counts for KPI metric cards.
class AnimatedCounter extends StatelessWidget {
  const AnimatedCounter({
    super.key,
    required this.value,
    required this.style,
  });

  final int value;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    if (AppMotion.reduceMotion(context)) {
      return Text('$value', style: style);
    }

    return TweenAnimationBuilder<int>(
      tween: IntTween(begin: 0, end: value),
      duration: AppMotion.slow,
      curve: AppMotion.standard,
      builder: (context, current, _) => Text('$current', style: style),
    );
  }
}
