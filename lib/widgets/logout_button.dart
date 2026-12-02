import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../providers/cart_provider.dart';

/// Shared logout button that signs out through [AuthProvider], prevents
/// double-taps, and pops pushed routes back to [AuthGate].
class LogoutButton extends StatelessWidget {
  const LogoutButton({
    super.key,
    this.expanded = false,
  });

  final bool expanded;

  Future<void> _handleLogout(BuildContext context) async {
    final authProvider = context.read<AuthProvider>();
    if (authProvider.isLoggingOut) return;

    final success = await authProvider.logout();
    if (!context.mounted) return;

    if (success) {
      // Clear any role-locked cart items so they never leak across sessions.
      try {
        context.read<CartProvider>().clear();
      } catch (_) {
        // CartProvider may be omitted in isolated auth widget tests.
      }
      Navigator.of(context).popUntil((route) => route.isFirst);
      return;
    }

    final message = authProvider.errorMessage ?? 'Could not sign out.';
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final isLoggingOut = context.watch<AuthProvider>().isLoggingOut;

    if (expanded) {
      return SizedBox(
        width: double.infinity,
        child: OutlinedButton.icon(
          onPressed: isLoggingOut ? null : () => _handleLogout(context),
          icon: isLoggingOut
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.logout_rounded),
          label: Text(isLoggingOut ? 'Logging Out...' : 'Log Out'),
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
      onPressed: isLoggingOut ? null : () => _handleLogout(context),
      tooltip: 'Log out',
      icon: isLoggingOut
          ? const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : const Icon(Icons.logout_rounded),
    );
  }
}
