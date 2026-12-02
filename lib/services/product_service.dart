import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/product.dart';

/// Streams water purifier catalog products from the Firestore `products` collection.
class ProductService {
  ProductService({FirebaseFirestore? firestore}) : _firestoreOverride = firestore;

  final FirebaseFirestore? _firestoreOverride;

  FirebaseFirestore get _db => _firestoreOverride ?? FirebaseFirestore.instance;

  /// Streams all products from Firestore, sorted alphabetically by name.
  Stream<List<Product>> streamProducts() {
    return _db.collection('products').snapshots().map((snapshot) {
      final products = snapshot.docs.map(Product.fromFirestore).toList();
      products.sort(
        (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
      );
      return products;
    });
  }
}
