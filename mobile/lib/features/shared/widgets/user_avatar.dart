import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';

/// Circular initials avatar styled with the brand mint palette.
class UserAvatar extends StatelessWidget {
  const UserAvatar({super.key, required this.name, this.radius = 20});

  final String name;
  final double radius;

  @override
  Widget build(BuildContext context) => CircleAvatar(
    radius: radius,
    backgroundColor: AppColors.avatarMint,
    child: Text(
      Formatters.initials(name),
      style: const TextStyle(
        color: AppColors.green,
        fontWeight: FontWeight.w700,
      ),
    ),
  );
}
