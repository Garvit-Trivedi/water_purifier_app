import 'package:material_ui/material_ui.dart';

import '../../models/order_model.dart';
import '../../widgets/order_detail_sections.dart';

/// Displays full item breakdown, delivery address, and status for an [OrderModel].
class OrderDetailScreen extends StatelessWidget {
  const OrderDetailScreen({super.key, required this.order});

  final OrderModel order;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: Text('Order #${order.shortId}')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                OrderStatusCard(order: order),
                const SizedBox(height: 16),
                Text('Delivery Address', style: theme.textTheme.titleMedium),
                const SizedBox(height: 8),
                OrderAddressCard(address: order.address),
                const SizedBox(height: 16),
                Text(
                  'Items (${order.totalItems})',
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                OrderItemsAndTotalsSection(order: order),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
