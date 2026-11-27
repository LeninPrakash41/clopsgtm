import 'package:material_ui/material_ui.dart';

import 'core/theme/app_theme.dart';
import 'features/auth/session_gate.dart';

class ClopsGtmApp extends StatelessWidget {
  const ClopsGtmApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Clops GTM',
    debugShowCheckedModeBanner: false,
    theme: AppTheme.light(),
    home: const SessionGate(),
  );
}
