import 'package:material_ui/material_ui.dart';

import '../config/constants.dart';
import '../models/cart_item.dart';
import '../models/product.dart';
import 'auth_text_field.dart';

/// Delivery address form section used by [CheckoutScreen].
class CheckoutAddressForm extends StatelessWidget {
  const CheckoutAddressForm({
    super.key,
    required this.nameController,
    required this.phoneController,
    required this.line1Controller,
    required this.cityController,
    required this.pincodeController,
  });

  final TextEditingController nameController;
  final TextEditingController phoneController;
  final TextEditingController line1Controller;
  final TextEditingController cityController;
  final TextEditingController pincodeController;

  static final RegExp _phoneRegex = RegExp(
    '^\\d{${AppDefaults.phoneLength}}\$',
  );
  static final RegExp _pincodeRegex = RegExp(
    '^\\d{${AppDefaults.pincodeLength}}\$',
  );

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AuthTextField(
          controller: nameController,
          label: 'Full Name',
          prefixIcon: Icons.person_outline_rounded,
          textInputAction: TextInputAction.next,
          validator: (v) =>
              (v?.trim() ?? '').isEmpty ? 'Name is required' : null,
        ),
        const SizedBox(height: 12),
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
        const SizedBox(height: 12),
        AuthTextField(
          controller: line1Controller,
          label: 'Address Line',
          hintText: 'House no., street, landmark',
          prefixIcon: Icons.home_outlined,
          textInputAction: TextInputAction.next,
          validator: (v) =>
              (v?.trim() ?? '').isEmpty ? 'Address line is required' : null,
        ),
        const SizedBox(height: 12),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: AuthTextField(
                controller: cityController,
                label: 'City',
                prefixIcon: Icons.location_city_outlined,
                textInputAction: TextInputAction.next,
                validator: (v) =>
                    (v?.trim() ?? '').isEmpty ? 'City is required' : null,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: AuthTextField(
                controller: pincodeController,
                label: 'Pincode',
                hintText: '6-digit code',
                prefixIcon: Icons.pin_drop_outlined,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.done,
                validator: (v) => _pincodeRegex.hasMatch((v ?? '').trim())
                    ? null
                    : 'Enter a 6-digit pincode',
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Payment method selector card for [CheckoutScreen].
class CheckoutPaymentSelector extends StatelessWidget {
  const CheckoutPaymentSelector({
    super.key,
    required this.selectedMethod,
    required this.enabled,
    required this.onChanged,
  });

  final String selectedMethod;
  final bool enabled;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Card(
      child: RadioGroup<String>(
        groupValue: selectedMethod,
        onChanged: (value) {
          if (enabled && value != null) onChanged(value);
        },
        child: Column(
          children: [
            const RadioListTile<String>(
              value: AppPaymentMethods.cod,
              title: Text(AppStrings.codTitle),
              subtitle: Text(AppStrings.codSubtitle),
              secondary: Icon(Icons.payments_outlined),
            ),
            Divider(height: 1, color: colors.outlineVariant),
            const RadioListTile<String>(
              value: AppPaymentMethods.razorpay,
              enabled: false,
              title: Text(AppStrings.razorpayTitle),
              subtitle: Text(AppStrings.comingSoon),
              secondary: Icon(Icons.credit_card_outlined),
            ),
          ],
        ),
      ),
    );
  }
}

/// Itemized order summary card for [CheckoutScreen].
class CheckoutSummaryCard extends StatelessWidget {
  const CheckoutSummaryCard({
    super.key,
    required this.items,
    required this.totalItems,
    required this.subtotal,
  });

  final List<CartItem> items;
  final int totalItems;
  final double subtotal;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Card(
      color: colors.surfaceContainerLow,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            for (final item in items)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${item.name} × ${item.quantity}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      Product.formatPrice(item.lineTotal),
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
            const Divider(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Text(
                    'Total ($totalItems items)',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  Product.formatPrice(subtotal),
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: colors.primary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
