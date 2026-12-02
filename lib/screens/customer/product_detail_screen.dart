import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/app_user.dart';
import '../../models/product.dart';
import '../../providers/auth_provider.dart';
import '../../providers/cart_provider.dart';
import '../../widgets/cart_icon_button.dart';
import '../../widgets/pricing_access_guard.dart';
import '../../widgets/product_image.dart';

/// Displays full details, Hero zoomable image, and role-specific pricing for a [Product].
class ProductDetailScreen extends StatelessWidget {
  const ProductDetailScreen({
    super.key,
    required this.product,
  });

  final Product product;

  void _openLightbox(BuildContext context) {
    if (!(ModalRoute.of(context)?.isCurrent ?? true)) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) => _ProductImageLightbox(product: product),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final appUser = authProvider.appUser;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    if (authProvider.isLoadingProfile ||
        appUser == null ||
        (appUser.role == UserRole.dealer && !appUser.approved)) {
      return PricingAccessGuard(
        title: product.name,
        appUser: appUser,
        isLoading: authProvider.isLoadingProfile,
      );
    }

    final isDealer = appUser.canViewWholesalePricing;
    final pricingRole = isDealer ? UserRole.dealer : UserRole.customer;
    final price = product.priceForRole(pricingRole);
    final discountPct = isDealer ? product.dealerDiscountPercent : 0;
    final inStock = product.stock > 0;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          product.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: const [CartIconButton()],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                GestureDetector(
                  onTap: () => _openLightbox(context),
                  child: SizedBox(
                    height: 260,
                    width: double.infinity,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        ProductImage(
                          imageUrl: product.imageUrl,
                          borderRadius: BorderRadius.circular(20),
                          heroTag: 'product-image-${product.id}',
                        ),
                        Positioned(
                          right: 10,
                          bottom: 10,
                          child: Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: colors.surface.withValues(alpha: 0.85),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.zoom_in_rounded,
                              size: 20,
                              color: colors.onSurface,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    if (product.category.isNotEmpty)
                      Chip(
                        label: Text(product.category),
                        backgroundColor: colors.primaryContainer,
                        labelStyle: TextStyle(
                          color: colors.onPrimaryContainer,
                          fontWeight: FontWeight.w600,
                        ),
                        side: BorderSide.none,
                      ),
                    Chip(
                      label: Text(
                        inStock
                            ? 'In Stock (${product.stock})'
                            : 'Out of Stock',
                      ),
                      backgroundColor: inStock
                          ? colors.secondaryContainer
                          : colors.errorContainer,
                      labelStyle: TextStyle(
                        color: inStock
                            ? colors.onSecondaryContainer
                            : colors.onErrorContainer,
                        fontWeight: FontWeight.w600,
                      ),
                      side: BorderSide.none,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  product.name,
                  style: theme.textTheme.headlineSmall,
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 10,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      Product.formatPrice(price),
                      style: theme.textTheme.headlineMedium?.copyWith(
                        color: colors.primary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    if (isDealer) ...[
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: colors.tertiaryContainer,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          'Wholesale Price',
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: colors.onTertiaryContainer,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      if (discountPct > 0)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: colors.secondaryContainer,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            '$discountPct% OFF',
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: colors.onSecondaryContainer,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                    ],
                  ],
                ),
                const SizedBox(height: 20),
                Text(
                  'Description',
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                Text(
                  product.description.isNotEmpty
                      ? product.description
                      : 'No description available for this product.',
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: colors.onSurfaceVariant,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: FilledButton.icon(
              onPressed: inStock
                  ? () {
                      final result = context.read<CartProvider>().addItem(
                            product,
                            role: pricingRole,
                          );
                      ScaffoldMessenger.of(context)
                        ..hideCurrentSnackBar()
                        ..showSnackBar(
                          SnackBar(
                            content: Text(result.message),
                          ),
                        );
                    }
                  : null,
              icon: const Icon(Icons.add_shopping_cart_rounded),
              label: Text(inStock ? 'Add to Cart' : 'Out of Stock'),
            ),
          ),
        ),
      ),
    );
  }
}

/// Full-screen pinch-to-zoom lightbox opened when tapping the product image.
class _ProductImageLightbox extends StatelessWidget {
  const _ProductImageLightbox({required this.product});

  final Product product;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text(
          product.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: Colors.white),
        ),
      ),
      body: Center(
        child: InteractiveViewer(
          minScale: 0.8,
          maxScale: 4.0,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: AspectRatio(
              aspectRatio: 1,
              child: ProductImage(
                imageUrl: product.imageUrl,
                fit: BoxFit.contain,
                heroTag: 'product-image-${product.id}',
              ),
            ),
          ),
        ),
      ),
    );
  }
}
