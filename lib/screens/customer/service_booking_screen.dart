import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../config/constants.dart';
import '../../providers/auth_provider.dart';
import '../../services/service_request_service.dart';
import '../../widgets/auth_error_banner.dart';
import '../../widgets/order_status_chip.dart';
import '../../widgets/service_booking_fields.dart';
import 'my_services_screen.dart';

/// Form screen allowing customers to book installation, repair, filter change,
/// or annual maintenance visits.
class ServiceBookingScreen extends StatefulWidget {
  const ServiceBookingScreen({
    super.key,
    this.serviceRequestService,
    this.popOnSuccess = false,
  });

  final ServiceRequestService? serviceRequestService;

  /// When opened from [MyServicesScreen], pops back instead of pushing a second copy.
  final bool popOnSuccess;

  @override
  State<ServiceBookingScreen> createState() => _ServiceBookingScreenState();
}

class _ServiceBookingScreenState extends State<ServiceBookingScreen> {
  final _formKey = GlobalKey<FormState>();
  final _productNameController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _dateController = TextEditingController();
  final _phoneController = TextEditingController();
  final _addressController = TextEditingController();

  late ServiceRequestService _service;
  String? _selectedIssueType;
  DateTime? _preferredDate;
  bool _isSubmitting = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _service =
        widget.serviceRequestService ?? context.read<ServiceRequestService>();
  }

  @override
  void dispose() {
    _productNameController.dispose();
    _descriptionController.dispose();
    _dateController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  Future<void> _pickPreferredDate() async {
    if (_isSubmitting) return;
    final now = DateTime.now();
    final tomorrow = DateTime(
      now.year,
      now.month,
      now.day,
    ).add(const Duration(days: 1));
    final lastDate = tomorrow.add(
      const Duration(days: AppDefaults.maxServiceBookingDaysAhead),
    );

    final picked = await showDatePicker(
      context: context,
      initialDate: _preferredDate ?? tomorrow,
      firstDate: tomorrow,
      lastDate: lastDate,
    );

    if (picked != null && mounted) {
      setState(() {
        _preferredDate = picked;
        _dateController.text = formatShortDate(picked);
      });
    }
  }

  Future<void> _submit() async {
    if (_isSubmitting) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final user = context.read<AuthProvider>().appUser;
    if (user == null) {
      setState(
        () => _errorMessage = 'Please sign in again to submit a request.',
      );
      return;
    }
    if (_preferredDate == null) return;

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    try {
      await _service.createRequest(
        user: user,
        productName: _productNameController.text,
        issueType: _selectedIssueType!,
        description: _descriptionController.text,
        preferredDate: _preferredDate!,
        phone: _phoneController.text,
        address: _addressController.text,
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Service request submitted!')),
        );

      if (widget.popOnSuccess) {
        Navigator.of(context).pop();
      } else {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute<void>(builder: (_) => const MyServicesScreen()),
        );
      }
    } on ServiceRequestException catch (e) {
      if (mounted) setState(() => _errorMessage = e.message);
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.bookServiceTitle)),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 540),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_errorMessage != null) ...[
                      AuthErrorBanner(message: _errorMessage!),
                      const SizedBox(height: 16),
                    ],
                    ServiceBookingFields(
                      productNameController: _productNameController,
                      descriptionController: _descriptionController,
                      dateController: _dateController,
                      phoneController: _phoneController,
                      addressController: _addressController,
                      selectedIssueType: _selectedIssueType,
                      preferredDate: _preferredDate,
                      enabled: !_isSubmitting,
                      onIssueTypeChanged: (val) =>
                          setState(() => _selectedIssueType = val),
                      onPickDate: _pickPreferredDate,
                      isFutureDate: _service.isFutureDate,
                    ),
                    const SizedBox(height: 24),
                    FilledButton(
                      onPressed: _isSubmitting ? null : _submit,
                      child: _isSubmitting
                          ? Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.2,
                                    color: colors.onPrimary,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                const Text('Submitting...'),
                              ],
                            )
                          : const Text('Submit Service Request'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
