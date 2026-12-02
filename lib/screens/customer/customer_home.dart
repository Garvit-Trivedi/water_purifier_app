import 'package:material_ui/material_ui.dart';

import '../../config/constants.dart';
import '../../services/product_service.dart';
import 'customer_catalog_screen.dart';
import 'my_services_screen.dart';
import 'service_booking_screen.dart';

/// Home screen for authenticated customers displaying the product catalog along
/// with customer-only navigation to Book Service and My Services.
class CustomerHome extends StatelessWidget {
  const CustomerHome({super.key, this.productService});

  final ProductService? productService;

  void _onDestinationSelected(BuildContext context, int index) {
    if (!(ModalRoute.of(context)?.isCurrent ?? true)) return;
    if (index == 1) {
      Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => const ServiceBookingScreen()),
      );
    } else if (index == 2) {
      Navigator.of(
        context,
      ).push(MaterialPageRoute<void>(builder: (_) => const MyServicesScreen()));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: CustomerCatalogScreen(productService: productService),
      bottomNavigationBar: NavigationBar(
        selectedIndex: 0,
        onDestinationSelected: (index) =>
            _onDestinationSelected(context, index),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.storefront_outlined),
            selectedIcon: Icon(Icons.storefront_rounded),
            label: 'Shop',
          ),
          NavigationDestination(
            icon: Icon(Icons.build_outlined),
            label: AppStrings.bookServiceTitle,
          ),
          NavigationDestination(
            icon: Icon(Icons.home_repair_service_outlined),
            label: AppStrings.myServicesTitle,
          ),
        ],
      ),
    );
  }
}
