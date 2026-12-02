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

  /// Formats a numeric price in INR (`₹`) with Indian thousand/lakh separators
  /// and omits `.00` on whole amounts (e.g. `12500` -> `₹12,500`).
  static String formatPrice(double price) {
    if (!price.isFinite || price < 0) return '₹0';
    final isWhole = price.truncateToDouble() == price;
    final fixed = price.toStringAsFixed(isWhole ? 0 : 2);
    final parts = fixed.split('.');
    final intPart = parts[0];
    final decPart = parts.length > 1 ? '.${parts[1]}' : '';

    if (intPart.length <= 3) {
      return '₹$intPart$decPart';
    }

    final lastThree = intPart.substring(intPart.length - 3);
    final remaining = intPart.substring(0, intPart.length - 3);
    final formattedRemaining = remaining.replaceAllMapped(
      RegExp(r'\B(?=(\d{2})+(?!\d))'),
      (_) => ',',
    );
    return '₹$formattedRemaining,$lastThree$decPart';
  }

  /// Creates a [Product] safely from a Firestore document snapshot, tolerating
  /// missing, null, integer, or string-encoded numeric fields.
  factory Product.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? <String, dynamic>{};

    return Product(
      id: doc.id,
      name: _parseString(data['name']),
      category: _parseString(data['category']),
      description: _parseString(data['description']),
      imageUrl: _parseString(data['imageUrl']),
      retailPrice: _parseDouble(data['retailPrice']),
      wholesalePrice: _parseDouble(data['wholesalePrice']),
      stock: _parseInt(data['stock']),
    );
  }

  static String _parseString(dynamic value) {
    if (value == null) return '';
    return value.toString().trim();
  }

  static double _parseDouble(dynamic value) {
    if (value is num) {
      final result = value.toDouble();
      return result.isFinite && result >= 0 ? result : 0.0;
    }
    if (value is String) {
      final parsed = double.tryParse(value.trim());
      if (parsed != null && parsed.isFinite && parsed >= 0) {
        return parsed;
      }
    }
    return 0.0;
  }

  static int _parseInt(dynamic value) {
    if (value is num) {
      if (!value.isFinite) return 0;
      final result = value.toInt();
      return result >= 0 ? result : 0;
    }
    if (value is String) {
      final parsed = int.tryParse(value.trim());
      if (parsed != null && parsed >= 0) {
        return parsed;
      }
    }
    return 0;
  }
}
