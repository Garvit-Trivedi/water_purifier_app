import 'package:material_ui/material_ui.dart';

import '../models/app_user.dart';

/// Account-type selector (`Customer` vs `Dealer`) with dealer approval notice.
class RoleSelectorCard extends StatelessWidget {
  const RoleSelectorCard({
    super.key,
    required this.selectedRole,
    required this.enabled,
    required this.onRoleChanged,
  });

  final UserRole selectedRole;
  final bool enabled;
  final ValueChanged<UserRole> onRoleChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Account Type',
          style: theme.textTheme.labelLarge?.copyWith(
            color: colors.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 8),
        SegmentedButton<UserRole>(
          segments: const [
            ButtonSegment<UserRole>(
              value: UserRole.customer,
              label: Text('Customer'),
              icon: Icon(Icons.person_outline_rounded),
            ),
            ButtonSegment<UserRole>(
              value: UserRole.dealer,
              label: Text('Dealer'),
              icon: Icon(Icons.storefront_outlined),
            ),
          ],
          selected: {selectedRole},
          onSelectionChanged: enabled
              ? (selection) => onRoleChanged(selection.first)
              : null,
        ),
        if (selectedRole == UserRole.dealer) ...[
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: colors.primaryContainer.withValues(alpha: 0.45),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.info_outline_rounded,
                  size: 18,
                  color: colors.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Dealer accounts require admin approval before accessing the dealer dashboard.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
