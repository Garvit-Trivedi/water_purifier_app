import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../config/app_theme.dart';
import '../../models/service_request.dart';
import '../../providers/auth_provider.dart';
import '../../services/service_request_service.dart';
import '../../widgets/app_state_view.dart';
import '../../widgets/order_status_chip.dart';
import 'service_booking_screen.dart';

/// Displays the signed-in customer's booked service requests streamed from Firestore.
class MyServicesScreen extends StatefulWidget {
  const MyServicesScreen({
    super.key,
    this.serviceRequestService,
  });

  final ServiceRequestService? serviceRequestService;

  @override
  State<MyServicesScreen> createState() => _MyServicesScreenState();
}

class _MyServicesScreenState extends State<MyServicesScreen> {
  late ServiceRequestService _service;
  late Stream<List<ServiceRequest>> _requestsStream;
  String? _userId;

  @override
  void initState() {
    super.initState();
    _service =
        widget.serviceRequestService ?? context.read<ServiceRequestService>();
    _userId = context.read<AuthProvider>().user?.uid;
    _requestsStream = _userId != null
        ? _service.streamUserRequests(_userId!)
        : const Stream<List<ServiceRequest>>.empty();
  }

  void _retryStream() {
    if (_userId == null) return;
    setState(() {
      _requestsStream = _service.streamUserRequests(_userId!);
    });
  }

  void _openBookService() {
    if (!(ModalRoute.of(context)?.isCurrent ?? true)) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const ServiceBookingScreen(popOnSuccess: true),
      ),
    );
  }

  String _friendlyError(Object? error) {
    debugPrint('MyServicesScreen stream error: $error');
    if (error is FirebaseException) {
      switch (error.code) {
        case 'permission-denied':
          return 'You do not have permission to view service requests.';
        case 'unavailable':
        case 'deadline-exceeded':
          return 'Connection issue while loading service requests.';
      }
    }
    return 'Unable to load your service requests right now.';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    if (_userId == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('My Services')),
        body: const Center(
          child: Text('Please sign in to view your service requests.'),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Services'),
        actions: [
          IconButton(
            tooltip: 'Book Service',
            onPressed: _openBookService,
            icon: const Icon(Icons.add_circle_outline_rounded),
          ),
        ],
      ),
      body: StreamBuilder<List<ServiceRequest>>(
        stream: _requestsStream,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting &&
              !snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return AppStateView(
              icon: Icons.cloud_off_rounded,
              title: _friendlyError(snapshot.error),
              subtitle: 'Please check your connection and try again.',
              actionLabel: 'Retry',
              actionIcon: Icons.refresh_rounded,
              onAction: _retryStream,
              isError: true,
            );
          }

          final requests = snapshot.data ?? const <ServiceRequest>[];
          if (requests.isEmpty) {
            return AppStateView(
              icon: Icons.home_repair_service_outlined,
              title: 'No service requests yet',
              subtitle:
                  'Need installation, filter change, or repair? Book a technician visit anytime.',
              actionLabel: 'Book Service',
              actionIcon: Icons.build_outlined,
              onAction: _openBookService,
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            itemCount: requests.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final request = requests[index];
              return Card(
                elevation: 0,
                color: colors.surfaceContainerLowest,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(
                    color: colors.outlineVariant.withValues(alpha: 0.8),
                  ),
                ),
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
                              request.productName.isNotEmpty
                                  ? request.productName
                                  : 'Water Purifier Service',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          _ServiceStatusChip(status: request.status),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 12,
                        runSpacing: 6,
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.build_outlined,
                                size: 16,
                                color: colors.primary,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                request.issueType.isNotEmpty
                                    ? request.issueType
                                    : 'Service',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.calendar_today_outlined,
                                size: 16,
                                color: colors.onSurfaceVariant,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                'Preferred: ${formatShortDate(request.preferredDate)}',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: colors.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      if (request.description.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(
                          request.description,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ],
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

class _ServiceStatusChip extends StatelessWidget {
  const _ServiceStatusChip({required this.status});

  final ServiceRequestStatus status;

  @override
  Widget build(BuildContext context) {
    final statusColors = AppStatusColors.of(context);
    final (Color bg, Color fg) = switch (status) {
      ServiceRequestStatus.pending =>
        (statusColors.pendingBg, statusColors.pendingFg),
      ServiceRequestStatus.inProgress =>
        (statusColors.inProgressBg, statusColors.inProgressFg),
      ServiceRequestStatus.completed =>
        (statusColors.completedBg, statusColors.completedFg),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status.label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: fg,
              fontWeight: FontWeight.w700,
            ),
      ),
    );
  }
}
