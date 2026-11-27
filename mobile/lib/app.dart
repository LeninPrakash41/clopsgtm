import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'core/theme/app_theme.dart';
import 'features/auth/session_gate.dart';
import 'features/splash/splash_screen.dart';
import 'state/session_provider.dart';

class ClopsGtmApp extends ConsumerWidget {
  const ClopsGtmApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Begin restoring session and onboarding flag immediately while splash plays
    // without rebuilding MaterialApp on auth state changes.
    ref.listen(sessionProvider, (_, _) {});
    ref.listen(onboardingSeenProvider, (_, _) {});
    final splashDuration = ref.watch(splashDurationProvider);

    return MaterialApp(
      title: 'Clops GTM',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      home: splashDuration <= Duration.zero
          ? const SessionGate()
          : ClopsSplashScreen(
              duration: splashDuration,
              nextScreen: (_) => const SessionGate(),
            ),
    );
  }
}
