import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/service_request.dart';
import '../../providers/auth_provider.dart';
import '../../services/service_request_service.dart';
import '../../widgets/auth_error_banner.dart';
import '../../widgets/auth_text_field.dart';
import '../../widgets/order_status_chip.dart';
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

  static final RegExp _phoneRegex = RegExp(r'^\d{10}$');

  String? _selectedIssueType;
  DateTime? _preferredDate;
  bool _isSubmitting = false;
  String? _errorMessage;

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
    final tomorrow = DateTime(now.year, now.month, now.day)
        .add(const Duration(days: 1));
    final lastDate = tomorrow.add(const Duration(days: 90));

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

    final selectedDate = _preferredDate;
    if (selectedDate == null) return;

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    try {
      final service = widget.serviceRequestService ??
          context.read<ServiceRequestService>();
      await service.createRequest(
        user: user,
        productName: _productNameController.text,
        issueType: _selectedIssueType!,
        description: _descriptionController.text,
        preferredDate: selectedDate,
        phone: _phoneController.text,
        address: _addressController.text,
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Service request submitted!'),
          ),
        );

      if (widget.popOnSuccess) {
        Navigator.of(context).pop();
      } else {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute<void>(
            builder: (_) => const MyServicesScreen(),
          ),
        );
      }
    } on ServiceRequestException catch (e) {
      if (mounted) {
        setState(() => _errorMessage = e.message);
      }
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Book Service'),
      ),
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
                    AuthTextField(
                      controller: _productNameController,
                      label: 'Product Name',
                      hintText: 'e.g. AquaPure RO+UV 8L Purifier',
                      prefixIcon: Icons.water_drop_outlined,
                      textInputAction: TextInputAction.next,
                      validator: (v) => (v?.trim() ?? '').isEmpty
                          ? 'Product name is required'
                          : null,
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      initialValue: _selectedIssueType,
                      isExpanded: true,
                      decoration: InputDecoration(
                        labelText: 'Issue Type',
                        prefixIcon: const Icon(Icons.build_outlined),
                        filled: true,
                        fillColor: colors.surfaceContainerLowest,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      items: [
                        for (final issue in kServiceIssueTypes)
                          DropdownMenuItem<String>(
                            value: issue,
                            child: Text(issue),
                          ),
                      ],
                      onChanged: _isSubmitting
                          ? null
                          : (value) =>
                              setState(() => _selectedIssueType = value),
                      validator: (value) => value == null || value.isEmpty
                          ? 'Please select an issue type'
                          : null,
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _descriptionController,
                      minLines: 3,
                      maxLines: 5,
                      textInputAction: TextInputAction.next,
                      decoration: InputDecoration(
                        labelText: 'Description',
                        hintText: 'Describe the issue or service needed',
                        alignLabelWithHint: true,
                        prefixIcon: const Icon(Icons.notes_rounded),
                        filled: true,
                        fillColor: colors.surfaceContainerLowest,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      validator: (v) => (v?.trim() ?? '').isEmpty
                          ? 'Description is required'
                          : null,
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _dateController,
                      readOnly: true,
                      onTap: _pickPreferredDate,
                      decoration: InputDecoration(
                        labelText: 'Preferred Date',
                        hintText: 'Select a future date',
                        prefixIcon: const Icon(Icons.calendar_today_outlined),
                        suffixIcon: const Icon(Icons.arrow_drop_down_rounded),
                        filled: true,
                        fillColor: colors.surfaceContainerLowest,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      validator: (_) {
                        final date = _preferredDate;
                        if (date == null) {
                          return 'Please choose a preferred date';
                        }
                        final now = DateTime.now();
                        final today = DateTime(now.year, now.month, now.day);
                        final chosen = DateTime(date.year, date.month, date.day);
                        if (!chosen.isAfter(today)) {
                          return 'Preferred date must be in the future';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    AuthTextField(
                      controller: _phoneController,
                      label: 'Phone Number',
                      hintText: '10-digit mobile number',
                      prefixIcon: Icons.phone_outlined,
                      keyboardType: TextInputType.phone,
                      textInputAction: TextInputAction.next,
                      validator: (v) {
                        if (!_phoneRegex.hasMatch((v ?? '').trim())) {
                          return 'Enter a valid 10-digit phone number';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _addressController,
                      minLines: 2,
                      maxLines: 4,
                      textInputAction: TextInputAction.done,
                      decoration: InputDecoration(
                        labelText: 'Service Address',
                        hintText: 'House no., street, city, pincode',
                        alignLabelWithHint: true,
                        prefixIcon: const Icon(Icons.location_on_outlined),
                        filled: true,
                        fillColor: colors.surfaceContainerLowest,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      validator: (v) => (v?.trim() ?? '').isEmpty
                          ? 'Address is required'
                          : null,
                    ),
                    const SizedBox(height: 24),
                    FilledButton(
                      onPressed: _isSubmitting ? null : _submit,
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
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
