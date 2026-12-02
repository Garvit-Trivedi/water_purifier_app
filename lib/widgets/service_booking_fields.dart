import 'package:material_ui/material_ui.dart';

import '../config/constants.dart';
import 'auth_text_field.dart';

/// Input fields for [ServiceBookingScreen] with client-side validation.
class ServiceBookingFields extends StatelessWidget {
  const ServiceBookingFields({
    super.key,
    required this.productNameController,
    required this.descriptionController,
    required this.dateController,
    required this.phoneController,
    required this.addressController,
    required this.selectedIssueType,
    required this.preferredDate,
    required this.enabled,
    required this.onIssueTypeChanged,
    required this.onPickDate,
    required this.isFutureDate,
  });

  final TextEditingController productNameController;
  final TextEditingController descriptionController;
  final TextEditingController dateController;
  final TextEditingController phoneController;
  final TextEditingController addressController;
  final String? selectedIssueType;
  final DateTime? preferredDate;
  final bool enabled;
  final ValueChanged<String?> onIssueTypeChanged;
  final VoidCallback onPickDate;
  final bool Function(DateTime date) isFutureDate;

  static final RegExp _phoneRegex = RegExp(
    '^\\d{${AppDefaults.phoneLength}}\$',
  );

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AuthTextField(
          controller: productNameController,
          label: 'Product Name',
          hintText: 'e.g. AquaPure RO+UV 8L Purifier',
          prefixIcon: Icons.water_drop_outlined,
          textInputAction: TextInputAction.next,
          validator: (v) =>
              (v?.trim() ?? '').isEmpty ? 'Product name is required' : null,
        ),
        const SizedBox(height: 16),
        DropdownButtonFormField<String>(
          initialValue: selectedIssueType,
          isExpanded: true,
          decoration: const InputDecoration(
            labelText: 'Issue Type',
            prefixIcon: Icon(Icons.build_outlined),
          ),
          items: [
            for (final issue in AppIssueTypes.all)
              DropdownMenuItem<String>(value: issue, child: Text(issue)),
          ],
          onChanged: enabled ? onIssueTypeChanged : null,
          validator: (value) => value == null || value.isEmpty
              ? 'Please select an issue type'
              : null,
        ),
        const SizedBox(height: 16),
        TextFormField(
          controller: descriptionController,
          minLines: 3,
          maxLines: 5,
          textInputAction: TextInputAction.next,
          decoration: const InputDecoration(
            labelText: 'Description',
            hintText: 'Describe the issue or service needed',
            alignLabelWithHint: true,
            prefixIcon: Icon(Icons.notes_rounded),
          ),
          validator: (v) =>
              (v?.trim() ?? '').isEmpty ? 'Description is required' : null,
        ),
        const SizedBox(height: 16),
        TextFormField(
          controller: dateController,
          readOnly: true,
          onTap: onPickDate,
          decoration: const InputDecoration(
            labelText: 'Preferred Date',
            hintText: 'Select a future date',
            prefixIcon: Icon(Icons.calendar_today_outlined),
            suffixIcon: Icon(Icons.arrow_drop_down_rounded),
          ),
          validator: (_) {
            final date = preferredDate;
            if (date == null) return 'Please choose a preferred date';
            if (!isFutureDate(date)) {
              return 'Preferred date must be in the future';
            }
            return null;
          },
        ),
        const SizedBox(height: 16),
        AuthTextField(
          controller: phoneController,
          label: 'Phone Number',
          hintText: '10-digit mobile number',
          prefixIcon: Icons.phone_outlined,
          keyboardType: TextInputType.phone,
          textInputAction: TextInputAction.next,
          validator: (v) => _phoneRegex.hasMatch((v ?? '').trim())
              ? null
              : 'Enter a valid 10-digit phone number',
        ),
        const SizedBox(height: 16),
        TextFormField(
          controller: addressController,
          minLines: 2,
          maxLines: 4,
          textInputAction: TextInputAction.done,
          decoration: const InputDecoration(
            labelText: 'Service Address',
            hintText: 'House no., street, city, pincode',
            alignLabelWithHint: true,
            prefixIcon: Icon(Icons.location_on_outlined),
          ),
          validator: (v) =>
              (v?.trim() ?? '').isEmpty ? 'Address is required' : null,
        ),
      ],
    );
  }
}
