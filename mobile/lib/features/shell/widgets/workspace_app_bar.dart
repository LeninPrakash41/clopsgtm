import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/formatters.dart';
import '../../shared/widgets/user_avatar.dart';

/// Persistent curved gradient top app bar shared across primary workspace tabs.
class WorkspaceAppBar extends StatelessWidget implements PreferredSizeWidget {
  const WorkspaceAppBar({
    super.key,
    required this.userName,
    this.dateLabel,
    this.greeting,
    this.onProfileTap,
    this.onNotificationTap,
    this.trailing,
  });

  final String userName;
  final String? dateLabel;
  final String? greeting;
  final VoidCallback? onProfileTap;
  final VoidCallback? onNotificationTap;
  final Widget? trailing;

  static const double _barHeight = 72;
  static const BorderRadius _bottomCurve = BorderRadius.vertical(
    bottom: Radius.circular(24),
  );

  @override
  Size get preferredSize => const Size.fromHeight(_barHeight);

  @override
  Widget build(BuildContext context) {
    final displayName = Formatters.displayName(userName);
    final displayDate = dateLabel ?? Formatters.fullDateUppercase();
    final displayGreeting = greeting ?? Formatters.greeting();
    final greetingWithName = '$displayGreeting, $displayName';

    return DecoratedBox(
      decoration: const BoxDecoration(
        borderRadius: _bottomCurve,
        boxShadow: [
          BoxShadow(
            color: AppColors.heroShadow,
            blurRadius: 16,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: _bottomCurve,
        child: DecoratedBox(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [
                AppColors.heroStart,
                AppColors.heroEnd,
                AppColors.appBarEnd,
              ],
              stops: [0.0, 0.58, 1.0],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: Stack(
            children: [
              Positioned(
                right: -28,
                top: -36,
                child: IgnorePointer(
                  child: Container(
                    width: 132,
                    height: 132,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.heroMint.withValues(alpha: 0.09),
                    ),
                  ),
                ),
              ),
              AppBar(
                automaticallyImplyLeading: false,
                toolbarHeight: _barHeight,
                backgroundColor: Colors.transparent,
                surfaceTintColor: Colors.transparent,
                systemOverlayStyle: SystemUiOverlayStyle.light,
                elevation: 0,
                scrolledUnderElevation: 0,
                titleSpacing: AppSpacing.xl,
                title: Semantics(
                  button: onProfileTap != null,
                  label: onProfileTap != null
                      ? 'Open settings'
                      : 'Signed-in profile',
                  child: InkWell(
                    onTap: onProfileTap,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    splashColor: Colors.white.withValues(alpha: 0.12),
                    highlightColor: Colors.white.withValues(alpha: 0.08),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: 4,
                        horizontal: 2,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(2),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: AppColors.heroMint.withValues(
                                  alpha: 0.5,
                                ),
                                width: 1.5,
                              ),
                            ),
                            child: UserAvatar(name: displayName, radius: 19),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Flexible(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  displayDate,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTextStyles.caption.copyWith(
                                    color: AppColors.heroMint,
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.65,
                                    height: 1.2,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  greetingWithName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTextStyles.cardTitle.copyWith(
                                    color: Colors.white,
                                    fontSize: 15.5,
                                    height: 1.25,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                actions: [
                  if (trailing != null || onNotificationTap != null)
                    Padding(
                      padding: const EdgeInsets.only(right: AppSpacing.lg),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (trailing != null) ...[
                            trailing!,
                            if (onNotificationTap != null)
                              const SizedBox(width: AppSpacing.sm),
                          ],
                          if (onNotificationTap != null)
                            IconButton(
                              tooltip: 'Notifications',
                              style: IconButton.styleFrom(
                                backgroundColor: Colors.white.withValues(
                                  alpha: 0.14,
                                ),
                                foregroundColor: Colors.white,
                                side: BorderSide(
                                  color: Colors.white.withValues(alpha: 0.18),
                                ),
                              ),
                              onPressed: onNotificationTap,
                              icon: const Icon(
                                Icons.notifications_none_rounded,
                                size: 20,
                              ),
                            ),
                        ],
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
