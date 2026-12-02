import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/app_user.dart';
import '../providers/auth_provider.dart';
import 'logout_button.dart';

/// Shared guard scaffold shown when pricing cannot be displayed safely
/// (profile still loading, missing, or unapproved dealer).
class PricingAccessGuard extends StatelessWidget {
  const PricingAccessGuard({
    super.key,
    required this.title,
    required this.appUser,
    required this.isLoading,
  });

  final String title;
  final AppUser? appUser;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final colors = Theme.of(context).colorScheme;
    final authProvider = context.read<AuthProvider>();

    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        actions: const [LogoutButton()],
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.lock_outline_rounded, size: 48, color: colors.error),
              const SizedBox(height: 12),
              Text(
                appUser == null
                    ? 'Unable to verify account pricing.'
                    : 'Dealer account approval is required to view catalog pricing.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: authProvider.refreshUserData,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Retry'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

