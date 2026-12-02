import 'package:cloud_firestore/cloud_firestore.dart';

import '../config/constants.dart';
import '../models/product.dart';

/// Streams and filters water purifier catalog products from the Firestore `products` collection.
class ProductService {
  /// Creates a [ProductService] with an optional [FirebaseFirestore] instance for testing.
  ProductService({FirebaseFirestore? firestore})
    : _firestoreOverride = firestore;

  final FirebaseFirestore? _firestoreOverride;

  FirebaseFirestore get _db => _firestoreOverride ?? FirebaseFirestore.instance;

  /// Streams all products from Firestore, sorted alphabetically by name.
  Stream<List<Product>> streamProducts() {
    return _db.collection(AppCollections.products).snapshots().map((snapshot) {
      final products = snapshot.docs.map(Product.fromFirestore).toList();
      products.sort(
        (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
      );
      return products;
    });
  }

  /// Filters [products] by optional [category] and name [query] (case-insensitive).
  List<Product> filterProducts(
    List<Product> products, {
    String? category,
    String query = '',
  }) {
    final normalizedQuery = query.trim().toLowerCase();

    return products.where((product) {
      final matchesCategory =
          category == null ||
          product.category.toLowerCase() == category.toLowerCase();
      if (!matchesCategory) return false;
      if (normalizedQuery.isEmpty) return true;
      return product.name.toLowerCase().contains(normalizedQuery);
    }).toList();
  }
}
