import 'package:material_ui/material_ui.dart';

import '../config/app_theme.dart';
import '../models/order_model.dart';

/// Colored status badge shared across order screens using [AppStatusColors].
class OrderStatusChip extends StatelessWidget {
  const OrderStatusChip({super.key, required this.status});

  final OrderStatus status;

  @override
  Widget build(BuildContext context) {
    final statusColors = AppStatusColors.of(context);

    final (Color bg, Color fg) = switch (status) {
      OrderStatus.placed => (
        statusColors.confirmedBg,
        statusColors.confirmedFg,
      ),
      OrderStatus.confirmed => (
        statusColors.inProgressBg,
        statusColors.inProgressFg,
      ),
      OrderStatus.shipped => (statusColors.pendingBg, statusColors.pendingFg),
      OrderStatus.delivered => (
        statusColors.completedBg,
        statusColors.completedFg,
      ),
      OrderStatus.cancelled => (
        statusColors.cancelledBg,
        statusColors.cancelledFg,
      ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status.label,
        style: Theme.of(context).textTheme.labelSmall
            ?.copyWith(color: fg, fontWeight: FontWeight.w700),
      ),
    );
  }
}

const _shortMonths = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

/// Formats a date as `dd MMM yyyy` (e.g. `02 Dec 2026`).
String formatShortDate(
  DateTime? date, {
  String fallback = 'Date not specified',
}) {
  if (date == null) return fallback;
  final day = date.day.toString().padLeft(2, '0');
  return '$day ${_shortMonths[date.month - 1]} ${date.year}';
}

/// Formats a [DateTime] cleanly without external formatting dependencies.
String formatOrderDate(DateTime? date) {
  if (date == null) return 'Pending timestamp';
  final hour24 = date.hour;
  final period = hour24 >= 12 ? 'PM' : 'AM';
  final hour12 = (hour24 % 12 == 0 ? 12 : hour24 % 12).toString();
  final min = date.minute.toString().padLeft(2, '0');
  return '${formatShortDate(date)}, $hour12:$min $period';
}
