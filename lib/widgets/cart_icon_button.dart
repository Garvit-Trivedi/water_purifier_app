import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../providers/cart_provider.dart';
import '../screens/customer/cart_screen.dart';

/// AppBar action displaying the shopping cart icon with a live item-count badge.
class CartIconButton extends StatelessWidget {
  const CartIconButton({super.key});

  @override
  Widget build(BuildContext context) {
    final totalItems = context.watch<CartProvider>().totalItems;

    return IconButton(
      tooltip: 'Cart',
      onPressed: () {
        if (!(ModalRoute.of(context)?.isCurrent ?? true)) return;
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => const CartScreen(),
          ),
        );
      },
      icon: Badge(
        isLabelVisible: totalItems > 0,
        label: Text('$totalItems'),
        child: const Icon(Icons.shopping_cart_outlined),
      ),
    );
  }
}

