import 'package:flutter/foundation.dart';

import '../config/constants.dart';
import '../models/app_user.dart';
import '../models/cart_item.dart';
import '../models/product.dart';

/// Result returned by cart mutations so the UI can show clear user feedback.
class CartActionResult {
  const CartActionResult._({required this.success, required this.message});

  /// Creates a successful [CartActionResult] with a display [message].
  const CartActionResult.ok(String message)
    : this._(success: true, message: message);

  /// Creates a failed [CartActionResult] with an error [message].
  const CartActionResult.error(String message)
    : this._(success: false, message: message);

  final bool success;
  final String message;
}

/// Manages shopping cart state, enforcing role-based price locking, stock limits,
/// and dealer bulk minimum quantities.
class CartProvider extends ChangeNotifier {
  static const int dealerMinQuantity = AppDefaults.dealerMinOrderQty;
  static const int customerMinQuantity = AppDefaults.customerMinOrderQty;

  final Map<String, CartItem> _items = <String, CartItem>{};

  /// Unmodifiable list of current cart items in insertion order.
  List<CartItem> get items => List.unmodifiable(_items.values);

  /// Total number of units across all items in the cart.
  int get totalItems =>
      _items.values.fold(0, (sum, item) => sum + item.quantity);

  /// Sum of `price * quantity` across all cart items using locked unit prices.
  double get subtotal =>
      _items.values.fold(0.0, (sum, item) => sum + item.lineTotal);

  /// Whether the cart currently has no items.
  bool get isEmpty => _items.isEmpty;

  /// Adds [product] to the cart using a unit price locked to [role].
  ///
  /// - Dealers get `wholesalePrice` with a minimum quantity of 10 per item.
  /// - Customers get `retailPrice` with a minimum quantity of 1 per item.
  /// - Blocks adding beyond `product.stock`.
  CartActionResult addItem(
    Product product, {
    required UserRole? role,
    int? quantity,
  }) {
    if (product.stock <= 0) {
      return const CartActionResult.error('This product is out of stock.');
    }

    final isDealer = role == UserRole.dealer;
    final minQty = isDealer ? dealerMinQuantity : customerMinQuantity;
    final existing = _items[product.id];

    if (existing == null) {
      if (product.stock < minQty) {
        return CartActionResult.error(
          isDealer
              ? 'Minimum dealer order is $dealerMinQuantity units, but only ${product.stock} in stock.'
              : 'Insufficient stock available.',
        );
      }

      final targetQty = quantity ?? minQty;
      if (targetQty < minQty) {
        return CartActionResult.error(
          isDealer
              ? 'Dealers must order at least $dealerMinQuantity units per item.'
              : 'Minimum quantity is $customerMinQuantity.',
        );
      }
      if (targetQty > product.stock) {
        return CartActionResult.error(
          'Only ${product.stock} units available in stock.',
        );
      }

      final lockedPrice = product.priceForRole(role);
      _items[product.id] = CartItem(
        productId: product.id,
        name: product.name,
        imageUrl: product.imageUrl,
        price: lockedPrice,
        quantity: targetQty,
        maxStock: product.stock,
        minQuantity: minQty,
      );
      notifyListeners();

      return CartActionResult.ok(
        targetQty == 1
            ? 'Added "${product.name}" to cart'
            : 'Added $targetQty × "${product.name}" to cart',
      );
    }

    final addQty = quantity ?? 1;
    if (addQty <= 0) {
      return const CartActionResult.error('Quantity must be greater than 0.');
    }

    final newQty = existing.quantity + addQty;
    if (newQty > product.stock) {
      return CartActionResult.error(
        'Cannot add more than ${product.stock} units in stock.',
      );
    }

    // Preserve the price that was locked when the item was first added.
    _items[product.id] = existing.copyWith(
      quantity: newQty,
      maxStock: product.stock,
    );
    notifyListeners();

    return CartActionResult.ok(
      addQty == 1
          ? 'Added "${product.name}" to cart'
          : 'Added $addQty × "${product.name}" to cart',
    );
  }

  /// Removes the item matching [productId] from the cart.
  void removeItem(String productId) {
    if (_items.remove(productId) != null) {
      notifyListeners();
    }
  }

  /// Increases quantity of [productId] by 1 unless stock limit is reached.
  CartActionResult increaseQty(String productId) {
    final existing = _items[productId];
    if (existing == null) {
      return const CartActionResult.error('Item not found in cart.');
    }

    final maxStock = existing.maxStock;
    if (maxStock != null && existing.quantity >= maxStock) {
      return CartActionResult.error(
        'Maximum available stock ($maxStock) reached.',
      );
    }

    _items[productId] = existing.copyWith(quantity: existing.quantity + 1);
    notifyListeners();
    return CartActionResult.ok('Updated quantity to ${existing.quantity + 1}.');
  }

  /// Decreases quantity of [productId] by 1 while enforcing role minimum
  /// (10 for dealers, 1 for customers).
  CartActionResult decreaseQty(String productId, {UserRole? role}) {
    final existing = _items[productId];
    if (existing == null) {
      return const CartActionResult.error('Item not found in cart.');
    }

    final isDealer =
        role == UserRole.dealer || existing.minQuantity >= dealerMinQuantity;
    final minQty = isDealer ? dealerMinQuantity : existing.minQuantity;

    if (existing.quantity <= minQty) {
      return CartActionResult.error(
        isDealer
            ? 'Minimum quantity for dealers is $dealerMinQuantity units per item. Swipe left to remove.'
            : 'Minimum quantity is 1. Swipe left to remove.',
      );
    }

    _items[productId] = existing.copyWith(quantity: existing.quantity - 1);
    notifyListeners();
    return CartActionResult.ok('Updated quantity to ${existing.quantity - 1}.');
  }

  /// Removes all items from the cart.
  void clear() {
    if (_items.isEmpty) return;
    _items.clear();
    notifyListeners();
  }
}
