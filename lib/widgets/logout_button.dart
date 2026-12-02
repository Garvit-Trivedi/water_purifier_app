import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';

/// Shared logout button that signs out through [AuthProvider].
///
/// Renders as an [IconButton] in app bars when [expanded] is `false`, or as a
/// full-width tonal button when [expanded] is `true`.
class LogoutButton extends StatelessWidget {
  const LogoutButton({
    super.key,
    this.expanded = false,
  });

  final bool expanded;

  @override
  Widget build(BuildContext context) {
    final authProvider = context.read<AuthProvider>();

    if (expanded) {
      return SizedBox(
        width: double.infinity,
        child: OutlinedButton.icon(
          onPressed: authProvider.logout,
          icon: const Icon(Icons.logout_rounded),
          label: const Text('Log Out'),
          style: OutlinedButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
        ),
      );
    }

    return IconButton(
      onPressed: authProvider.logout,
      tooltip: 'Log out',
      icon: const Icon(Icons.logout_rounded),
    );
  }
}

