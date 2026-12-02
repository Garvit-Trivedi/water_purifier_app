import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import 'cart_icon_button.dart';
import 'logout_button.dart';
import 'my_orders_button.dart';

/// Shared placeholder scaffold for authenticated role-specific home screens.
class RolePlaceholderHome extends StatelessWidget {
  const RolePlaceholderHome({
    super.key,
    required this.appBarTitle,
    required this.heading,
    required this.description,
    required this.icon,
    this.primaryAction,
  });

  final String appBarTitle;
  final String heading;
  final String description;
  final IconData icon;
  final Widget? primaryAction;

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().appUser;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(appBarTitle),
        actions: const [MyOrdersButton(), CartIconButton(), LogoutButton()],
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Card(
                elevation: 0,
                color: colors.surfaceContainerLow,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                  side: BorderSide(color: colors.outlineVariant),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(28),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircleAvatar(
                        radius: 34,
                        backgroundColor: colors.primaryContainer,
                        child: Icon(
                          icon,
                          size: 34,
                          color: colors.onPrimaryContainer,
                        ),
                      ),
                      const SizedBox(height: 18),
                      Text(
                        heading,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (user != null && user.name.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(
                          'Welcome, ${user.name}',
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: colors.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                      const SizedBox(height: 10),
                      Text(
                        description,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 24),
                      if (primaryAction != null) ...[
                        primaryAction!,
                        const SizedBox(height: 12),
                      ],
                      const LogoutButton(expanded: true),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

