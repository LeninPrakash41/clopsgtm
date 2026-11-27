import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../state/session_provider.dart';
import '../shared/widgets/loading_view.dart';
import '../shell/workspace_shell.dart';
import 'auth_screen.dart';

/// Top-level session gate that switches between [AuthScreen] and [WorkspaceShell].
class SessionGate extends ConsumerWidget {
  const SessionGate({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sessionAsync = ref.watch(sessionProvider);

    return sessionAsync.when(
      loading: () => const Scaffold(body: LoadingView()),
      error: (_, _) => const AuthScreen(),
      data: (account) =>
          account == null ? const AuthScreen() : const WorkspaceShell(),
    );
  }
}
