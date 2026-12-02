import 'package:material_ui/material_ui.dart';

import '../../widgets/role_placeholder_home.dart';
import '../customer/customer_catalog_screen.dart';

/// Home screen for approved dealers with access to wholesale catalog pricing.
class DealerHome extends StatelessWidget {
  const DealerHome({super.key});

  @override
  Widget build(BuildContext context) {
    return RolePlaceholderHome(
      appBarTitle: 'Dealer Portal',
      heading: 'Dealer Home',
      description:
          'Manage purifier inventory, fulfill customer orders, and browse wholesale pricing.',
      icon: Icons.storefront_rounded,
      primaryAction: SizedBox(
        width: double.infinity,
        child: FilledButton.icon(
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
      ),
    );
  }
}
