import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../state/session_provider.dart';
import '../onboarding/onboarding_screen.dart';
import '../shared/widgets/fade_through_switcher.dart';
import '../shared/widgets/loading_view.dart';
import '../shell/workspace_shell.dart';
import 'auth_screen.dart';

/// Top-level gate that routes between [OnboardingScreen], [AuthScreen],
/// and [WorkspaceShell] without double loading screens.
class SessionGate extends ConsumerWidget {
  const SessionGate({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sessionAsync = ref.watch(sessionProvider);
    final onboardingAsync = ref.watch(onboardingSeenProvider);

    final Widget child;
    if (sessionAsync.isLoading ||
        (sessionAsync.value == null && onboardingAsync.isLoading)) {
      child = const Scaffold(
        key: ValueKey('session-loading'),
        body: LoadingView(showBrand: true),
      );
    } else if (sessionAsync.value != null) {
      child = const WorkspaceShell(key: ValueKey('session-workspace'));
    } else if (!(onboardingAsync.value ?? false)) {
      child = const OnboardingScreen(key: ValueKey('session-onboarding'));
    } else {
      child = const AuthScreen(key: ValueKey('session-auth'));
    }

    return FadeThroughSwitcher(
      alignment: Alignment.center,
      child: child,
    );
  }
}
