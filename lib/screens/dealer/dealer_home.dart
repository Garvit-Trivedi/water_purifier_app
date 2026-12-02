import 'package:material_ui/material_ui.dart';

import '../../config/constants.dart';
import '../../widgets/role_placeholder_home.dart';
import '../customer/customer_catalog_screen.dart';
import '../customer/order_history_screen.dart';

/// Home screen for approved dealers with access to wholesale catalog pricing.
class DealerHome extends StatelessWidget {
  const DealerHome({super.key});

  @override
  Widget build(BuildContext context) {
    return RolePlaceholderHome(
      appBarTitle: AppStrings.dealerPortalTitle,
      heading: 'Dealer Home',
      description: 'Manage purifier inventory, fulfill customer orders, and browse wholesale pricing.',
      icon: Icons.storefront_rounded,
      primaryAction: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FilledButton.icon(
            onPressed: () {
              if (!(ModalRoute.of(context)?.isCurrent ?? true)) return;
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const CustomerCatalogScreen(),
                ),
              );
            },
            icon: const Icon(Icons.inventory_2_outlined),
            label: const Text('Browse Wholesale Catalog'),
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: () {
              if (!(ModalRoute.of(context)?.isCurrent ?? true)) return;
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const OrderHistoryScreen(),
                ),
              );
            },
            icon: const Icon(Icons.receipt_long_outlined),
            label: const Text(AppStrings.myOrdersTitle),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
