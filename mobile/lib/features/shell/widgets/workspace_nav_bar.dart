import 'dart:ui';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';

/// Destination metadata for [WorkspaceNavBar].
class WorkspaceNavDestination {
  const WorkspaceNavDestination({
    required this.icon,
    required this.label,
  });

  final IconData icon;
  final String label;
}

/// Modern floating translucent dock navigation bar with a gliding pill indicator.
class WorkspaceNavBar extends StatelessWidget {
  const WorkspaceNavBar({
    super.key,
    required this.selectedIndex,
    required this.destinations,
    required this.onSelected,
  });

  final int selectedIndex;
  final List<WorkspaceNavDestination> destinations;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final reduce = AppMotion.reduceMotion(context);
    final duration = reduce ? Duration.zero : AppMotion.normal;
    final safeIndex = selectedIndex.clamp(0, destinations.length - 1);

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.xs,
          AppSpacing.lg,
          AppSpacing.md,
        ),
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Container(
              height: 66,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppRadius.hero),
                boxShadow: [
                  const BoxShadow(
                    color: AppColors.shadow,
                    blurRadius: 18,
                    offset: Offset(0, 6),
                  ),
                  BoxShadow(
                    color: AppColors.ink.withValues(alpha: 0.06),
                    blurRadius: 28,
                    offset: const Offset(0, 12),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.hero),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: AppColors.surface.withValues(alpha: 0.92),
                      borderRadius: BorderRadius.circular(AppRadius.hero),
                      border: Border.all(
                        color: AppColors.border.withValues(alpha: 0.95),
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(5),
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          final slotWidth =
                              constraints.maxWidth / destinations.length;

                          return Stack(
                            children: [
                              AnimatedPositioned(
                                duration: duration,
                                curve: AppMotion.standard,
                                left: safeIndex * slotWidth,
                                top: 0,
                                bottom: 0,
                                width: slotWidth,
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    color: AppColors.mintTint,
                                    borderRadius: BorderRadius.circular(18),
                                    border: Border.all(
                                      color: AppColors.green.withValues(
                                        alpha: 0.14,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              Row(
                                children: destinations.asMap().entries.map((
                                  entry,
                                ) {
                                  final index = entry.key;
                                  final item = entry.value;
                                  final selected = index == safeIndex;

                                  return Expanded(
                                    child: _NavBarItem(
                                      destination: item,
                                      selected: selected,
                                      duration: duration,
                                      onTap: () {
                                        if (!selected) {
                                          HapticFeedback.selectionClick();
                                        }
                                        onSelected(index);
                                      },
                                    ),
                                  );
                                }).toList(),
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavBarItem extends StatelessWidget {
  const _NavBarItem({
    required this.destination,
    required this.selected,
    required this.duration,
    required this.onTap,
  });

  final WorkspaceNavDestination destination;
  final bool selected;
  final Duration duration;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: destination.label,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          splashColor: AppColors.green.withValues(alpha: 0.08),
          highlightColor: Colors.transparent,
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedScale(
                  scale: selected ? 1.06 : 0.96,
                  duration: duration,
                  curve: AppMotion.standard,
                  child: Icon(
                    destination.icon,
                    size: 21,
                    color: selected ? AppColors.green : AppColors.muted,
                  ),
                ),
                const SizedBox(height: 3),
                AnimatedDefaultTextStyle(
                  duration: duration,
                  curve: AppMotion.standard,
                  style: TextStyle(
                    fontFamily: AppTextStyles.fontFamily,
                    fontSize: 11,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    letterSpacing: selected ? -0.1 : 0,
                    color: selected ? AppColors.ink : AppColors.muted,
                  ),
                  child: Text(
                    destination.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
