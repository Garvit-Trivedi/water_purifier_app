import 'package:cloud_firestore/cloud_firestore.dart';

import '../config/constants.dart';
import 'app_user.dart';
import 'cart_item.dart';

/// Allowed order lifecycle statuses persisted in `orders/{orderId}.status`.
enum OrderStatus {
  placed(AppOrderStatus.placed),
  confirmed(AppOrderStatus.confirmed),
  shipped(AppOrderStatus.shipped),
  delivered(AppOrderStatus.delivered),
  cancelled(AppOrderStatus.cancelled);

  const OrderStatus(this.label);

  final String label;

  static OrderStatus fromString(dynamic raw) {
    final normalized = raw is String ? raw.trim().toLowerCase() : '';
    return OrderStatus.values.firstWhere(
      (s) => s.label.toLowerCase() == normalized,
      orElse: () => OrderStatus.placed,
    );
  }
}

/// Delivery address nested under `orders/{orderId}.address`.
class ShippingAddress {
  const ShippingAddress({
    required this.name,
    required this.phone,
    required this.line1,
    required this.city,
    required this.pincode,
  });

  final String name;
  final String phone;
  final String line1;
  final String city;
  final String pincode;

  Map<String, dynamic> toMap() {
    return {
      'name': name.trim(),
      'phone': phone.trim(),
      'line1': line1.trim(),
      'city': city.trim(),
      'pincode': pincode.trim(),
    };
  }

  factory ShippingAddress.fromMap(Map<String, dynamic> map) {
    return ShippingAddress(
      name: (map['name'] ?? '').toString().trim(),
      phone: (map['phone'] ?? '').toString().trim(),
      line1: (map['line1'] ?? '').toString().trim(),
      city: (map['city'] ?? '').toString().trim(),
      pincode: (map['pincode'] ?? '').toString().trim(),
    );
  }
}

/// Line item stored in `orders/{orderId}.items[]`.
class OrderItem {
  const OrderItem({
    required this.productId,
    required this.name,
    required this.imageUrl,
    required this.price,
    required this.quantity,
  });

  final String productId;
  final String name;
  final String imageUrl;
  final double price;
  final int quantity;

  double get lineTotal => price * quantity;

  factory OrderItem.fromCartItem(CartItem item) {
    return OrderItem(
      productId: item.productId,
      name: item.name,
      imageUrl: item.imageUrl,
      price: item.price,
      quantity: item.quantity,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'productId': productId,
      'name': name,
      'imageUrl': imageUrl,
      'price': price,
      'quantity': quantity,
    };
  }

  factory OrderItem.fromMap(Map<String, dynamic> map) {
    return OrderItem(
      productId: (map['productId'] ?? '').toString(),
      name: (map['name'] ?? '').toString(),
      imageUrl: (map['imageUrl'] ?? '').toString(),
      price: _parseDouble(map['price']),
      quantity: _parseInt(map['quantity']),
    );
  }
}

/// Order document persisted in the Firestore `orders` collection.
class OrderModel {
  const OrderModel({
    required this.id,
    required this.userId,
    required this.userName,
    required this.role,
    required this.items,
    required this.subtotal,
    required this.total,
    required this.address,
    required this.paymentMethod,
    this.paymentId,
    required this.status,
    this.createdAt,
  });

  final String id;
  final String userId;
  final String userName;
  final UserRole role;
  final List<OrderItem> items;
  final double subtotal;
  final double total;
  final ShippingAddress address;
  final String paymentMethod;
  final String? paymentId;
  final OrderStatus status;
  final DateTime? createdAt;

  /// Short uppercase identifier for display on cards.
  String get shortId =>
      id.length <= 8 ? id.toUpperCase() : id.substring(0, 8).toUpperCase();

  /// Total unit count across all line items.
  int get totalItems => items.fold(0, (acc, item) => acc + item.quantity);

  /// Serializes this order for Firestore persistence.
  Map<String, dynamic> toMap({bool useServerTimestamp = true}) {
    return {
      'userId': userId,
      'userName': userName,
      'role': role.value,
      'items': items.map((item) => item.toMap()).toList(),
      'subtotal': subtotal,
      'total': total,
      'address': address.toMap(),
      'paymentMethod': paymentMethod,
      'paymentId': paymentId,
      'status': status.label,
      'createdAt': useServerTimestamp
          ? FieldValue.serverTimestamp()
          : (createdAt != null ? Timestamp.fromDate(createdAt!) : null),
    };
  }

  /// Parses an [OrderModel] safely from a Firestore document snapshot.
  factory OrderModel.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? <String, dynamic>{};
    final rawItems = data['items'];
    final parsedItems = rawItems is List
        ? rawItems
              .whereType<Map>()
              .map((m) => OrderItem.fromMap(Map<String, dynamic>.from(m)))
              .toList()
        : const <OrderItem>[];

    final rawAddress = data['address'];
    final parsedAddress = rawAddress is Map
        ? ShippingAddress.fromMap(Map<String, dynamic>.from(rawAddress))
        : const ShippingAddress(
            name: '',
            phone: '',
            line1: '',
            city: '',
            pincode: '',
          );

    final timestamp = data['createdAt'];

    return OrderModel(
      id: doc.id,
      userId: (data['userId'] ?? '').toString(),
      userName: (data['userName'] ?? '').toString(),
      role: UserRole.fromString(data['role']),
      items: parsedItems,
      subtotal: _parseDouble(data['subtotal']),
      total: _parseDouble(data['total']),
      address: parsedAddress,
      paymentMethod: (data['paymentMethod'] ?? AppPaymentMethods.cod)
          .toString(),
      paymentId: data['paymentId']?.toString(),
      status: OrderStatus.fromString(data['status']),
      createdAt: timestamp is Timestamp ? timestamp.toDate() : null,
    );
  }
}

double _parseDouble(dynamic value) {
  if (value is num) {
    final d = value.toDouble();
    return d.isFinite && d >= 0 ? d : 0.0;
  }
  if (value is String) {
    final parsed = double.tryParse(value.trim());
    if (parsed != null && parsed.isFinite && parsed >= 0) return parsed;
  }
  return 0.0;
}

int _parseInt(dynamic value) {
  if (value is num && value.isFinite) {
    final i = value.toInt();
    return i >= 0 ? i : 0;
  }
  if (value is String) {
    final parsed = int.tryParse(value.trim());
    if (parsed != null && parsed >= 0) return parsed;
  }
  return 0;
}
