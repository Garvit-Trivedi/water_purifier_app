import 'package:material_ui/material_ui.dart';

import '../../services/product_service.dart';
import 'customer_catalog_screen.dart';

/// Home screen for authenticated customers displaying the product catalog.
class CustomerHome extends StatelessWidget {
  const CustomerHome({
    super.key,
    this.productService,
  });

  final ProductService? productService;

  @override
  Widget build(BuildContext context) {
    return CustomerCatalogScreen(productService: productService);
  }
}
