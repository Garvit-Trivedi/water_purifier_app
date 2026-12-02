import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../config/constants.dart';
import '../../providers/auth_provider.dart';
import '../../providers/cart_provider.dart';
import '../../widgets/app_state_view.dart';
import '../../widgets/cart_item_tile.dart';
import 'checkout_screen.dart';

/// Shopping cart screen with quantity controls, swipe-to-delete, subtotal,
/// and checkout entry point.
class CartScreen extends StatelessWidget {
  const CartScreen({super.key});

  void _showFeedback(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final cartProvider = context.watch<CartProvider>();
    final userRole = context.watch<AuthProvider>().role;
    final items = cartProvider.items;

    return Scaffold(
      appBar: AppBar(
        title: const Text(AppStrings.myCartTitle),
        actions: [
          if (items.isNotEmpty)
            TextButton(
              onPressed: () {
                cartProvider.clear();
                _showFeedback(context, 'Cart cleared');
              },
              child: const Text('Clear'),
            ),
        ],
      ),
      body: items.isEmpty
          ? AppStateView(
              icon: Icons.shopping_cart_outlined,
              title: AppStrings.emptyCartTitle,
              subtitle:
                  'Add water purifiers, filters, or spares to get started.',
              actionLabel: 'Browse Products',
              actionIcon: Icons.storefront_outlined,
              onAction: () {
                if (Navigator.of(context).canPop()) {
                  Navigator.of(context).pop();
                }
              },
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              itemCount: items.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final item = items[index];
                return CartItemTile(
                  item: item,
                  userRole: userRole,
                  onDecrease: () {
                    final result = cartProvider.decreaseQty(
                      item.productId,
                      role: userRole,
                    );
                    if (!result.success) {
                      _showFeedback(context, result.message);
                    }
                  },
                  onIncrease: () {
                    final result = cartProvider.increaseQty(item.productId);
                    if (!result.success) {
                      _showFeedback(context, result.message);
                    }
                  },
                  onRemove: () {
                    cartProvider.removeItem(item.productId);
                    _showFeedback(context, 'Removed "${item.name}" from cart');
                  },
                );
              },
            ),
      bottomNavigationBar: items.isEmpty
          ? null
          : CartSummaryBar(
              totalItems: cartProvider.totalItems,
              subtotal: cartProvider.subtotal,
              onCheckout: () {
                if (!(ModalRoute.of(context)?.isCurrent ?? true)) return;
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const CheckoutScreen(),
                  ),
                );
              },
            ),
    );
  }
}
