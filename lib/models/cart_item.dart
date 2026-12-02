/// Line item stored inside [CartProvider] with its price locked at add time.
class CartItem {
  const CartItem({
    required this.productId,
    required this.name,
    required this.imageUrl,
    required this.price,
    required this.quantity,
    this.maxStock,
    this.minQuantity = 1,
  });

  final String productId;
  final String name;
  final String imageUrl;

  /// Unit price locked at add time (`wholesalePrice` for dealer, `retailPrice` for customer).
  final double price;
  final int quantity;

  /// Available stock captured from the [Product] to prevent exceeding inventory.
  final int? maxStock;

  /// Minimum allowed quantity per item (10 for dealers, 1 for customers).
  final int minQuantity;

  /// Total line price (`price * quantity`).
  double get lineTotal => price * quantity;

  /// Returns a copy of this item with an updated [quantity] or [maxStock].
  CartItem copyWith({
    int? quantity,
    int? maxStock,
  }) {
    return CartItem(
      productId: productId,
      name: name,
      imageUrl: imageUrl,
      price: price,
      quantity: quantity ?? this.quantity,
      maxStock: maxStock ?? this.maxStock,
      minQuantity: minQuantity,
    );
  }
}

