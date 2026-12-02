import 'package:cloud_firestore/cloud_firestore.dart';

import 'app_user.dart';

/// Standard product categories supported in the catalog filter chips.
const List<String> kProductCategories = [
  'Purifiers',
  'Dispensers',
  'Pumps',
  'Filters',
  'Spares',
];

/// Water purifier catalog item stored in the Firestore `products` collection.
class Product {
  const Product({
    required this.id,
    required this.name,
    required this.category,
    required this.description,
    required this.imageUrl,
    required this.retailPrice,
    required this.wholesalePrice,
    required this.stock,
  });

  final String id;
  final String name;
  final String category;
  final String description;
  final String imageUrl;
  final double retailPrice;
  final double wholesalePrice;
  final int stock;

  /// Returns `wholesalePrice` for dealers and `retailPrice` for customers.
  double priceForRole(UserRole? role) {
    return role == UserRole.dealer ? wholesalePrice : retailPrice;
  }

  /// Formats a numeric price cleanly without trailing `.00` on whole amounts.
  static String formatPrice(double price) {
    final isWhole = price.truncateToDouble() == price;
    return '₹${price.toStringAsFixed(isWhole ? 0 : 2)}';
  }

  /// Creates a [Product] from a Firestore document snapshot.
  factory Product.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? <String, dynamic>{};

    return Product(
      id: doc.id,
      name: (data['name'] as String?)?.trim() ?? '',
      category: (data['category'] as String?)?.trim() ?? '',
      description: (data['description'] as String?)?.trim() ?? '',
      imageUrl: (data['imageUrl'] as String?)?.trim() ?? '',
      retailPrice: (data['retailPrice'] as num?)?.toDouble() ?? 0.0,
      wholesalePrice: (data['wholesalePrice'] as num?)?.toDouble() ?? 0.0,
      stock: (data['stock'] as num?)?.toInt() ?? 0,
    );
  }
}

