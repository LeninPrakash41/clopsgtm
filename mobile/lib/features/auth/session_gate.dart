import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_motion.dart';
import '../../state/session_provider.dart';
import '../shared/widgets/loading_view.dart';
import '../shell/workspace_shell.dart';
import 'auth_screen.dart';

/// Top-level session gate that smoothly transitions between [AuthScreen] and [WorkspaceShell].
class SessionGate extends ConsumerWidget {
  const SessionGate({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sessionAsync = ref.watch(sessionProvider);
    final duration = AppMotion.reduceMotion(context)
        ? Duration.zero
        : AppMotion.medium;

    final Widget child = sessionAsync.when(
      loading: () => const Scaffold(
        key: ValueKey('session-loading'),
        body: LoadingView(showBrand: true),
      ),
      error: (_, _) => const AuthScreen(key: ValueKey('session-auth-error')),
      data: (account) => account == null
          ? const AuthScreen(key: ValueKey('session-auth'))
          : const WorkspaceShell(key: ValueKey('session-workspace')),
    );

    return AnimatedSwitcher(
      duration: duration,
      switchInCurve: AppMotion.standard,
      switchOutCurve: Curves.easeInCubic,
      child: child,
    );
  }
}
