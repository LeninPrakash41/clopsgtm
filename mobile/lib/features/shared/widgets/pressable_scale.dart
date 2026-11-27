import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_motion.dart';

/// Tactile scale wrapper for interactive cards and buttons.
class PressableScale extends StatefulWidget {
  const PressableScale({
    super.key,
    required this.child,
    this.onTap,
    this.pressedScale = 0.975,
    this.haptic = false,
    this.scaleOnly = false,
  });

  final Widget child;
  final VoidCallback? onTap;
  final double pressedScale;
  final bool haptic;

  /// Scales on pointer press without intercepting child button taps.
  final bool scaleOnly;

  @override
  State<PressableScale> createState() => _PressableScaleState();
}

class _PressableScaleState extends State<PressableScale> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed == value || !mounted) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    if (widget.onTap == null && !widget.scaleOnly) return widget.child;
    final reduce = AppMotion.reduceMotion(context);
    final scaled = AnimatedScale(
      scale: (!reduce && _pressed) ? widget.pressedScale : 1.0,
      duration: AppMotion.fast,
      curve: AppMotion.standard,
      child: widget.child,
    );

    if (widget.scaleOnly) {
      return Listener(
        onPointerDown: (_) {
          _setPressed(true);
          if (widget.haptic) HapticFeedback.selectionClick();
        },
        onPointerUp: (_) => _setPressed(false),
        onPointerCancel: (_) => _setPressed(false),
        child: scaled,
      );
    }

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => _setPressed(true),
      onTapUp: (_) => _setPressed(false),
      onTapCancel: () => _setPressed(false),
      onTap: () {
        if (widget.haptic) HapticFeedback.selectionClick();
        widget.onTap?.call();
      },
      child: scaled,
    );
  }
}
