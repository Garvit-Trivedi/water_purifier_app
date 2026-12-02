import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../config/constants.dart';
import '../../models/service_request.dart';
import '../../providers/auth_provider.dart';
import '../../services/service_request_service.dart';
import '../../widgets/app_state_view.dart';
import '../../widgets/service_request_card.dart';
import 'service_booking_screen.dart';

/// Displays the signed-in customer's booked service requests streamed from Firestore.
class MyServicesScreen extends StatefulWidget {
  const MyServicesScreen({super.key, this.serviceRequestService});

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

  @override
  Widget build(BuildContext context) {
    if (_userId == null) {
      return Scaffold(
        appBar: AppBar(title: const Text(AppStrings.myServicesTitle)),
        body: const Center(
          child: Text('Please sign in to view your service requests.'),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text(AppStrings.myServicesTitle),
        actions: [
          IconButton(
            tooltip: AppStrings.bookServiceTitle,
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
              title: _service.friendlyErrorMessage(snapshot.error),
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
              title: AppStrings.noServicesYet,
              subtitle: 'Need installation, filter change, or repair? Book a technician visit anytime.',
              actionLabel: AppStrings.bookServiceTitle,
              actionIcon: Icons.build_outlined,
              onAction: _openBookService,
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            itemCount: requests.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (context, index) =>
                ServiceRequestCard(request: requests[index]),
          );
        },
      ),
    );
  }
}
