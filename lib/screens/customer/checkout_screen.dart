import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/order_model.dart';
import '../../models/product.dart';
import '../../providers/auth_provider.dart';
import '../../providers/cart_provider.dart';
import '../../services/order_service.dart';
import '../../widgets/auth_error_banner.dart';
import '../../widgets/auth_text_field.dart';
import 'order_success_screen.dart';

/// Checkout screen collecting delivery address, payment method, and placing
/// a transactional order via [OrderService].
class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({
    super.key,
    this.orderService,
  });

  final OrderService? orderService;

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _line1Controller = TextEditingController();
  final _cityController = TextEditingController();
  final _pincodeController = TextEditingController();

  String _paymentMethod = 'COD';
  bool _isPlacingOrder = false;
  String? _errorMessage;

  static final RegExp _phoneRegex = RegExp(r'^\d{10}$');
  static final RegExp _pincodeRegex = RegExp(r'^\d{6}$');

  @override
  void initState() {
    super.initState();
    final userName = context.read<AuthProvider>().appUser?.name ?? '';
    if (userName.isNotEmpty) {
      _nameController.text = userName;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _line1Controller.dispose();
    _cityController.dispose();
    _pincodeController.dispose();
    super.dispose();
  }

  Future<void> _placeOrder() async {
    if (_isPlacingOrder) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final authProvider = context.read<AuthProvider>();
    final cartProvider = context.read<CartProvider>();
    final user = authProvider.appUser;

    if (user == null) {
      setState(() => _errorMessage = 'Please sign in again to place an order.');
      return;
    }

    if (cartProvider.isEmpty) {
      setState(() => _errorMessage = 'Your cart is empty.');
      return;
    }

    setState(() {
      _isPlacingOrder = true;
      _errorMessage = null;
    });

    try {
      final service = widget.orderService ?? context.read<OrderService>();
      final order = await service.placeOrder(
        user: user,
        items: cartProvider.items,
        address: ShippingAddress(
          name: _nameController.text,
          phone: _phoneController.text,
          line1: _line1Controller.text,
          city: _cityController.text,
          pincode: _pincodeController.text,
        ),
        paymentMethod: _paymentMethod,
      );

      cartProvider.clear();

      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => OrderSuccessScreen(order: order),
        ),
      );
    } on OrderServiceException catch (e) {
      if (mounted) {
        setState(() => _errorMessage = e.message);
      }
    } finally {
      if (mounted) {
        setState(() => _isPlacingOrder = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final cartProvider = context.watch<CartProvider>();
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Checkout'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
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
                    Text(
                      'Delivery Address',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 12),
                    AuthTextField(
                      controller: _nameController,
                      label: 'Full Name',
                      prefixIcon: Icons.person_outline_rounded,
                      textInputAction: TextInputAction.next,
                      validator: (v) =>
                          (v?.trim() ?? '').isEmpty ? 'Name is required' : null,
                    ),
                    const SizedBox(height: 12),
                    AuthTextField(
                      controller: _phoneController,
                      label: 'Phone Number',
                      hintText: '10-digit mobile number',
                      prefixIcon: Icons.phone_outlined,
                      keyboardType: TextInputType.phone,
                      textInputAction: TextInputAction.next,
                      validator: (v) {
                        final digits = (v ?? '').trim();
                        if (!_phoneRegex.hasMatch(digits)) {
                          return 'Enter a valid 10-digit phone number';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    AuthTextField(
                      controller: _line1Controller,
                      label: 'Address Line',
                      hintText: 'House no., street, landmark',
                      prefixIcon: Icons.home_outlined,
                      textInputAction: TextInputAction.next,
                      validator: (v) => (v?.trim() ?? '').isEmpty
                          ? 'Address line is required'
                          : null,
                    ),
                    const SizedBox(height: 12),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: AuthTextField(
                            controller: _cityController,
                            label: 'City',
                            prefixIcon: Icons.location_city_outlined,
                            textInputAction: TextInputAction.next,
                            validator: (v) => (v?.trim() ?? '').isEmpty
                                ? 'City is required'
                                : null,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: AuthTextField(
                            controller: _pincodeController,
                            label: 'Pincode',
                            hintText: '6-digit code',
                            prefixIcon: Icons.pin_drop_outlined,
                            keyboardType: TextInputType.number,
                            textInputAction: TextInputAction.done,
                            validator: (v) {
                              final digits = (v ?? '').trim();
                              if (!_pincodeRegex.hasMatch(digits)) {
                                return 'Enter a 6-digit pincode';
                              }
                              return null;
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    Text(
                      'Payment Method',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Card(
                      elevation: 0,
                      color: colors.surfaceContainerLowest,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: BorderSide(color: colors.outlineVariant),
                      ),
                      child: RadioGroup<String>(
                        groupValue: _paymentMethod,
                        onChanged: (value) {
                          if (_isPlacingOrder || value == null) return;
                          setState(() => _paymentMethod = value);
                        },
                        child: Column(
                          children: [
                            RadioListTile<String>(
                              value: 'COD',
                              title: const Text('Cash on Delivery'),
                              subtitle: const Text(
                                'Pay in cash or UPI at the time of delivery',
                              ),
                              secondary: const Icon(Icons.payments_outlined),
                            ),
                            Divider(height: 1, color: colors.outlineVariant),
                            RadioListTile<String>(
                              value: 'Razorpay',
                              enabled: false,
                              title: const Text('Razorpay Online Payment'),
                              subtitle: const Text('Coming soon'),
                              secondary: const Icon(Icons.credit_card_outlined),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      'Order Summary',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Card(
                      elevation: 0,
                      color: colors.surfaceContainerLow,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: BorderSide(color: colors.outlineVariant),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          children: [
                            for (final item in cartProvider.items)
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
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                      ),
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
                                    'Total (${cartProvider.totalItems} items)',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style:
                                        theme.textTheme.titleMedium?.copyWith(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  Product.formatPrice(cartProvider.subtotal),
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
                    ),
                    const SizedBox(height: 24),
                    FilledButton(
                      onPressed: (_isPlacingOrder || cartProvider.isEmpty)
                          ? null
                          : _placeOrder,
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: _isPlacingOrder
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
                                const Text('Placing Order...'),
                              ],
                            )
                          : const Text('Place Order'),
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

