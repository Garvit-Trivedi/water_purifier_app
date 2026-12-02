import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../config/constants.dart';
import '../../models/order_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/cart_provider.dart';
import '../../services/order_service.dart';
import '../../widgets/auth_error_banner.dart';
import '../../widgets/checkout_sections.dart';
import 'order_success_screen.dart';

/// Checkout screen collecting delivery address, payment method, and placing
/// a transactional order via [OrderService].
class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key, this.orderService});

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

  String _paymentMethod = AppPaymentMethods.cod;
  bool _isPlacingOrder = false;
  String? _errorMessage;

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
      setState(() => _errorMessage = '${AppStrings.emptyCartTitle}.');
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
      if (mounted) setState(() => _errorMessage = e.message);
    } finally {
      if (mounted) setState(() => _isPlacingOrder = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cartProvider = context.watch<CartProvider>();
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.checkoutTitle)),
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
                      style: theme.textTheme.titleMedium,
                    ),
                    const SizedBox(height: 12),
                    CheckoutAddressForm(
                      nameController: _nameController,
                      phoneController: _phoneController,
                      line1Controller: _line1Controller,
                      cityController: _cityController,
                      pincodeController: _pincodeController,
                    ),
                    const SizedBox(height: 24),
                    Text('Payment Method', style: theme.textTheme.titleMedium),
                    const SizedBox(height: 8),
                    CheckoutPaymentSelector(
                      selectedMethod: _paymentMethod,
                      enabled: !_isPlacingOrder,
                      onChanged: (val) => setState(() => _paymentMethod = val),
                    ),
                    const SizedBox(height: 24),
                    Text('Order Summary', style: theme.textTheme.titleMedium),
                    const SizedBox(height: 8),
                    CheckoutSummaryCard(
                      items: cartProvider.items,
                      totalItems: cartProvider.totalItems,
                      subtotal: cartProvider.subtotal,
                    ),
                    const SizedBox(height: 24),
                    FilledButton(
                      onPressed: (_isPlacingOrder || cartProvider.isEmpty)
                          ? null
                          : _placeOrder,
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
                                const Text(AppStrings.placingOrder),
                              ],
                            )
                          : const Text(AppStrings.placeOrder),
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
