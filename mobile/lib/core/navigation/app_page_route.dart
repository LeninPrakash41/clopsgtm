import 'package:material_ui/material_ui.dart';

import '../theme/app_motion.dart';

/// Standardized page transition combining subtle vertical slide and fade.
class AppPageRoute<T> extends PageRouteBuilder<T> {
  AppPageRoute({required WidgetBuilder builder, super.settings})
    : super(
        transitionDuration: AppMotion.medium,
        reverseTransitionDuration: AppMotion.normal,
        pageBuilder: (context, _, _) => builder(context),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          if (AppMotion.reduceMotion(context)) return child;

          final curved = CurvedAnimation(
            parent: animation,
            curve: AppMotion.standard,
            reverseCurve: Curves.easeInCubic,
          );
          final slide = Tween<Offset>(
            begin: const Offset(0, 0.04),
            end: Offset.zero,
          ).animate(curved);

          return FadeTransition(
            opacity: curved,
            child: SlideTransition(position: slide, child: child),
          );
        },
      );
}
