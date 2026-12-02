import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/app_user.dart';
import '../../models/product.dart';
import '../../providers/auth_provider.dart';
import '../../services/product_service.dart';
import '../../widgets/app_state_view.dart';
import '../../widgets/cart_icon_button.dart';
import '../../widgets/logout_button.dart';
import '../../widgets/my_orders_button.dart';
import '../../widgets/pricing_access_guard.dart';
import '../../widgets/product_card.dart';
import 'product_detail_screen.dart';

/// Product catalog screen with search, category filters, and role-based pricing.
class CustomerCatalogScreen extends StatefulWidget {
  const CustomerCatalogScreen({
    super.key,
    this.productService,
  });

  final ProductService? productService;

  @override
  State<CustomerCatalogScreen> createState() => _CustomerCatalogScreenState();
}

class _CustomerCatalogScreenState extends State<CustomerCatalogScreen> {
  final _searchController = TextEditingController();
  late ProductService _productService;
  late Stream<List<Product>> _productsStream;

  String _searchQuery = '';
  String? _selectedCategory;

  @override
  void initState() {
    super.initState();
    _productService = widget.productService ?? context.read<ProductService>();
    _productsStream = _productService.streamProducts();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _retryStream() {
    setState(() {
      _productsStream = _productService.streamProducts();
    });
  }

  List<Product> _filterProducts(List<Product> products) {
    final query = _searchQuery.trim().toLowerCase();

    return products.where((product) {
      final matchesCategory = _selectedCategory == null ||
          product.category.toLowerCase() == _selectedCategory!.toLowerCase();

      if (!matchesCategory) return false;
      if (query.isEmpty) return true;

      return product.name.toLowerCase().contains(query);
    }).toList();
  }

  void _openProductDetail(Product product) {
    if (!(ModalRoute.of(context)?.isCurrent ?? true)) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ProductDetailScreen(product: product),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final appUser = authProvider.appUser;
    final colors = Theme.of(context).colorScheme;

    // Never render prices if the user's profile is still loading, missing, or unapproved.
    if (authProvider.isLoadingProfile ||
        appUser == null ||
        (appUser.role == UserRole.dealer && !appUser.approved)) {
      return PricingAccessGuard(
        title: 'Catalog Unavailable',
        appUser: appUser,
        isLoading: authProvider.isLoadingProfile,
      );
    }

    final isDealer = appUser.canViewWholesalePricing;
    final pricingRole = isDealer ? UserRole.dealer : UserRole.customer;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          isDealer ? 'Wholesale Catalog' : 'PureFlow Shop',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: const [MyOrdersButton(), CartIconButton(), LogoutButton()],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
            child: TextField(
              controller: _searchController,
              onChanged: (value) => setState(() => _searchQuery = value),
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'Search purifiers, filters, spares...',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        tooltip: 'Clear search',
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _searchQuery = '');
                        },
                        icon: const Icon(Icons.close_rounded),
                      )
                    : null,
                filled: true,
                fillColor: colors.surfaceContainerLowest,
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: colors.outlineVariant),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: colors.outlineVariant),
                ),
              ),
            ),
          ),
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: const Text('All'),
                    selected: _selectedCategory == null,
                    onSelected: (_) => setState(() => _selectedCategory = null),
                  ),
                ),
                for (final category in kProductCategories)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(category),
                      selected: _selectedCategory == category,
                      onSelected: (selected) {
                        setState(() {
                          _selectedCategory = selected ? category : null;
                        });
                      },
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: StreamBuilder<List<Product>>(
              stream: _productsStream,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting &&
                    !snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (snapshot.hasError) {
                  return AppStateView(
                    icon: Icons.cloud_off_rounded,
                    title: 'Failed to load products.',
                    subtitle: 'Check your connection and try again.',
                    actionLabel: 'Retry',
                    actionIcon: Icons.refresh_rounded,
                    onAction: _retryStream,
                    isError: true,
                  );
                }

                final filtered = _filterProducts(snapshot.data ?? const []);
                if (filtered.isEmpty) {
                  final hasActiveFilter =
                      _searchQuery.trim().isNotEmpty || _selectedCategory != null;
                  return AppStateView(
                    icon: Icons.water_drop_outlined,
                    title: 'No products found',
                    subtitle: hasActiveFilter
                        ? 'Try a different search term or category.'
                        : 'No products are currently available.',
                    actionLabel: hasActiveFilter ? 'Clear Filters' : 'Refresh',
                    actionIcon: hasActiveFilter
                        ? Icons.filter_alt_off_outlined
                        : Icons.refresh_rounded,
                    onAction: hasActiveFilter
                        ? () {
                            _searchController.clear();
                            setState(() {
                              _searchQuery = '';
                              _selectedCategory = null;
                            });
                          }
                        : _retryStream,
                  );
                }

                return GridView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                  gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: 230,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: 0.66,
                  ),
                  itemCount: filtered.length,
                  itemBuilder: (context, index) {
                    final product = filtered[index];
                    return ProductCard(
                      product: product,
                      userRole: pricingRole,
                      onTap: () => _openProductDetail(product),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
