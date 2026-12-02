import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/app_user.dart';
import '../../models/product.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/pricing_access_guard.dart';
import '../../widgets/product_image.dart';

/// Displays full details and role-specific pricing for a selected [Product].
class ProductDetailScreen extends StatelessWidget {
  const ProductDetailScreen({
    super.key,
    required this.product,
  });

  final Product product;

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
    final inStock = product.stock > 0;

    return Scaffold(
      appBar: AppBar(
        title: Text(product.name),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  height: 260,
                  width: double.infinity,
                  child: ProductImage(
                    imageUrl: product.imageUrl,
                    borderRadius: BorderRadius.circular(20),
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
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Text(
                      Product.formatPrice(price),
                      style: theme.textTheme.headlineMedium?.copyWith(
                        color: colors.primary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    if (isDealer) ...[
                      const SizedBox(width: 10),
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
                    ],
                  ],
                ),
                const SizedBox(height: 20),
                Text(
                  'Description',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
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
                      ScaffoldMessenger.of(context)
                        ..hideCurrentSnackBar()
                        ..showSnackBar(
                          SnackBar(
                            content: Text('Added "${product.name}" to cart'),
                          ),
                        );
                    }
                  : null,
              icon: const Icon(Icons.add_shopping_cart_rounded),
              label: Text(inStock ? 'Add to Cart' : 'Out of Stock'),
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
