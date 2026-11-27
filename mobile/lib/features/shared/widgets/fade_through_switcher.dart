import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_motion.dart';

/// Non-overlapping fade-through transition that fades out the outgoing child
/// before fading in the incoming child so overlapping text never ghosts.
class FadeThroughSwitcher extends StatelessWidget {
  const FadeThroughSwitcher({
    super.key,
    required this.child,
    this.alignment = Alignment.topLeft,
  });

  final Widget child;
  final AlignmentGeometry alignment;

  @override
  Widget build(BuildContext context) {
    final reduce = AppMotion.reduceMotion(context);

    return AnimatedSwitcher(
      duration: reduce ? Duration.zero : const Duration(milliseconds: 240),
      reverseDuration: reduce ? Duration.zero : const Duration(milliseconds: 85),
      switchInCurve: const Interval(0.38, 1.0, curve: Curves.easeOutCubic),
      switchOutCurve: Curves.easeIn,
      layoutBuilder: (currentChild, previousChildren) => Stack(
        alignment: alignment,
        children: [...previousChildren, ?currentChild],
      ),
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: child,
      ),
      child: child,
    );
  }
}
