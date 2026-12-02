import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../config/constants.dart';
import '../../models/order_model.dart';
import '../../providers/auth_provider.dart';
import '../../services/order_service.dart';
import '../../widgets/app_state_view.dart';
import '../../widgets/order_summary_card.dart';
import 'order_detail_screen.dart';

/// Displays the signed-in user's past orders streamed from Firestore, newest first.
class OrderHistoryScreen extends StatefulWidget {
  const OrderHistoryScreen({super.key, this.orderService});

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

  void _openOrderDetail(OrderModel order) {
    if (!(ModalRoute.of(context)?.isCurrent ?? true)) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => OrderDetailScreen(order: order)),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_userId == null) {
      return Scaffold(
        appBar: AppBar(title: const Text(AppStrings.myOrdersTitle)),
        body: const Center(child: Text('Please sign in to view your orders.')),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.myOrdersTitle)),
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
              title: _orderService.friendlyErrorMessage(snapshot.error),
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
              title: AppStrings.noOrdersYet,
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
              return OrderSummaryCard(
                order: order,
                onTap: () => _openOrderDetail(order),
              );
            },
          );
        },
      ),
    );
  }
}
