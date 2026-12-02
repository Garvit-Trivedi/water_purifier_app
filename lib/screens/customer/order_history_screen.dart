import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/order_model.dart';
import '../../models/product.dart';
import '../../providers/auth_provider.dart';
import '../../services/order_service.dart';
import '../../widgets/app_state_view.dart';
import '../../widgets/order_status_chip.dart';
import 'order_detail_screen.dart';

/// Displays the signed-in user's past orders streamed from Firestore, newest first.
class OrderHistoryScreen extends StatefulWidget {
  const OrderHistoryScreen({
    super.key,
    this.orderService,
  });

  final OrderService? orderService;

  @override
  State<OrderHistoryScreen> createState() => _OrderHistoryScreenState();
}

class _OrderHistoryScreenState extends State<OrderHistoryScreen> {
  late OrderService _orderService;
  late Stream<List<OrderModel>> _ordersStream;
  String? _userId;

  @override
  void initState() {
    super.initState();
    _orderService = widget.orderService ?? context.read<OrderService>();
    _userId = context.read<AuthProvider>().user?.uid;
    _ordersStream = _userId != null
        ? _orderService.streamUserOrders(_userId!)
        : const Stream<List<OrderModel>>.empty();
  }

  void _retryStream() {
    if (_userId == null) return;
    setState(() {
      _ordersStream = _orderService.streamUserOrders(_userId!);
    });
  }

  String _friendlyStreamError(Object? error) {
    debugPrint('OrderHistoryScreen stream error: $error');
    if (error is FirebaseException) {
      switch (error.code) {
        case 'permission-denied':
          return 'You do not have permission to view orders right now.';
        case 'unavailable':
        case 'deadline-exceeded':
          return 'Connection issue while loading orders. Please try again.';
      }
    }
    return 'Unable to load your orders right now.';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    if (_userId == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('My Orders')),
        body: const Center(
          child: Text('Please sign in to view your orders.'),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Orders'),
      ),
      body: StreamBuilder<List<OrderModel>>(
        stream: _ordersStream,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting &&
              !snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return AppStateView(
              icon: Icons.cloud_off_rounded,
              title: _friendlyStreamError(snapshot.error),
              subtitle: 'Please check your connection and try again.',
              actionLabel: 'Retry',
              actionIcon: Icons.refresh_rounded,
              onAction: _retryStream,
              isError: true,
            );
          }

          final orders = snapshot.data ?? const <OrderModel>[];
          if (orders.isEmpty) {
            return AppStateView(
              icon: Icons.receipt_long_outlined,
              title: 'No orders yet',
              subtitle:
                  'Your placed orders and delivery updates will appear here.',
              actionLabel: 'Browse Products',
              actionIcon: Icons.storefront_outlined,
              onAction: () {
                if (Navigator.of(context).canPop()) {
                  Navigator.of(context).popUntil((route) => route.isFirst);
                }
              },
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            itemCount: orders.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final order = orders[index];
              final itemLabel =
                  order.totalItems == 1 ? '1 item' : '${order.totalItems} items';

              return Card(
                elevation: 0,
                clipBehavior: Clip.antiAlias,
                color: colors.surfaceContainerLowest,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(
                    color: colors.outlineVariant.withValues(alpha: 0.8),
                  ),
                ),
                child: InkWell(
                  onTap: () {
                    if (!(ModalRoute.of(context)?.isCurrent ?? true)) return;
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => OrderDetailScreen(order: order),
                      ),
                    );
                  },
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                'Order #${order.shortId}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            OrderStatusChip(status: order.status),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          formatOrderDate(order.createdAt),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                '$itemLabel • ${order.paymentMethod}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: colors.onSurfaceVariant,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              Product.formatPrice(order.total),
                              style: theme.textTheme.titleMedium?.copyWith(
                                color: colors.primary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

