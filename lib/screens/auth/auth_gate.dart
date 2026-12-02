import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/app_user.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/logout_button.dart';
import '../customer/customer_home.dart';
import '../dealer/dealer_home.dart';
import 'login_screen.dart';
import 'pending_approval_screen.dart';

/// Root router that directs the user based on authentication, role, and approval status.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();

    if (authProvider.user == null) {
      return const LoginScreen();
    }

    if (authProvider.isLoadingProfile) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    final appUser = authProvider.appUser;
    if (appUser == null) {
      return Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.cloud_off_rounded, size: 48),
                const SizedBox(height: 12),
                Text(
                  authProvider.errorMessage ?? 'Unable to load your profile.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 20),
                FilledButton.icon(
                  onPressed: authProvider.refreshUserData,
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('Retry'),
                ),
                const SizedBox(height: 12),
                const SizedBox(width: 180, child: LogoutButton(expanded: true)),
              ],
            ),
          ),
        ),
      );
    }

    if (appUser.role == UserRole.customer) {
      return const CustomerHome();
    }

    return appUser.approved
        ? const DealerHome()
        : const PendingApprovalScreen();
  }
}

