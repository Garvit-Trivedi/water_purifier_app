import 'package:material_ui/material_ui.dart';

import '../screens/customer/order_history_screen.dart';

/// Shared AppBar icon button navigating to [OrderHistoryScreen].
class MyOrdersButton extends StatelessWidget {
  const MyOrdersButton({super.key});

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: 'My Orders',
      onPressed: () {
        if (!(ModalRoute.of(context)?.isCurrent ?? true)) return;
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => const OrderHistoryScreen(),
          ),
        );
      },
      icon: const Icon(Icons.receipt_long_outlined),
    );
  }
}

