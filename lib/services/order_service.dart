import 'package:cloud_firestore/cloud_firestore.dart';

import '../config/constants.dart';
import '../models/app_user.dart';
import '../models/cart_item.dart';
import '../models/order_model.dart';

/// Handles transactional order creation and real-time order streams in Firestore.
class OrderService {
  /// Creates an [OrderService] with an optional [FirebaseFirestore] instance for testing.
  OrderService({FirebaseFirestore? firestore}) : _firestoreOverride = firestore;

  final FirebaseFirestore? _firestoreOverride;

  FirebaseFirestore get _db => _firestoreOverride ?? FirebaseFirestore.instance;

  /// Atomically validates product stock, decrements stock for each ordered item,
  /// and creates a new document in `orders` with `status: 'Placed'` and
  /// `createdAt: serverTimestamp`.
  Future<OrderModel> placeOrder({
    required AppUser user,
    required List<CartItem> items,
    required ShippingAddress address,
    String paymentMethod = AppPaymentMethods.cod,
    String? paymentId,
  }) async {
    if (items.isEmpty) {
      throw const OrderServiceException('Your cart is empty.');
    }

    for (final item in items) {
      if (item.quantity <= 0) {
        throw OrderServiceException('Invalid quantity for "${item.name}".');
      }
      if (user.role == UserRole.dealer &&
          item.quantity < AppDefaults.dealerMinOrderQty) {
        throw OrderServiceException(
          'Dealers must order at least ${AppDefaults.dealerMinOrderQty} units of "${item.name}".',
        );
      }
    }

    try {
      return await _db.runTransaction<OrderModel>((transaction) async {
        // Firestore transactions require all reads before any writes.
        final stockUpdates =
            <({DocumentReference<Map<String, dynamic>> ref, int newStock})>[];

        for (final item in items) {
          final productRef = _db
              .collection(AppCollections.products)
              .doc(item.productId);
          final productSnap = await transaction.get(productRef);

          if (!productSnap.exists || productSnap.data() == null) {
            throw OrderServiceException(
              '"${item.name}" is no longer available.',
            );
          }

          final rawStock = productSnap.data()!['stock'];
          final currentStock = rawStock is num ? rawStock.toInt() : 0;

          if (currentStock < item.quantity) {
            throw OrderServiceException(
              currentStock <= 0
                  ? '"${item.name}" is out of stock.'
                  : 'Only $currentStock units of "${item.name}" left in stock.',
            );
          }

          stockUpdates.add((
            ref: productRef,
            newStock: currentStock - item.quantity,
          ));
        }

        for (final update in stockUpdates) {
          transaction.update(update.ref, {'stock': update.newStock});
        }

        final orderItems = items.map(OrderItem.fromCartItem).toList();
        final subtotal = orderItems.fold<double>(
          0.0,
          (acc, item) => acc + item.lineTotal,
        );
        final orderRef = _db.collection(AppCollections.orders).doc();

        final order = OrderModel(
          id: orderRef.id,
          userId: user.uid,
          userName: user.name.isNotEmpty ? user.name : address.name,
          role: user.role,
          items: orderItems,
          subtotal: subtotal,
          total: subtotal,
          address: address,
          paymentMethod: paymentMethod,
          paymentId: paymentId,
          status: OrderStatus.placed,
          createdAt: DateTime.now(),
        );

        transaction.set(orderRef, order.toMap(useServerTimestamp: true));
        return order;
      });
    } on OrderServiceException {
      rethrow;
    } on FirebaseException catch (e) {
      throw OrderServiceException(_mapFirestoreError(e));
    } catch (_) {
      throw const OrderServiceException(
        'Could not place your order right now. Please try again.',
      );
    }
  }

  /// Streams orders placed by [userId], sorted newest first in memory so no
  /// composite Firestore index is required on `(userId, createdAt)`.
  Stream<List<OrderModel>> streamUserOrders(String userId) {
    return _db
        .collection(AppCollections.orders)
        .where('userId', isEqualTo: userId)
        .snapshots()
        .map((snapshot) {
          final orders = snapshot.docs.map(OrderModel.fromFirestore).toList();
          orders.sort((a, b) {
            if (a.createdAt == null && b.createdAt == null) return 0;
            if (a.createdAt == null) return -1;
            if (b.createdAt == null) return 1;
            return b.createdAt!.compareTo(a.createdAt!);
          });
          return orders;
        });
  }

  /// Converts a Firestore stream [error] into a user-friendly message.
  String friendlyErrorMessage(Object? error) {
    if (error is FirebaseException) {
      return _mapFirestoreError(error);
    }
    return 'Unable to load your orders right now.';
  }

  String _mapFirestoreError(FirebaseException e) {
    switch (e.code) {
      case 'permission-denied':
        return 'You do not have permission to place or view orders.';
      case 'unavailable':
      case 'deadline-exceeded':
        return 'Connection lost. Please check your internet and try again.';
      case 'aborted':
        return 'Inventory changed while placing your order. Please try again.';
      default:
        return 'Could not complete order request. Please try again.';
    }
  }
}

/// User-friendly exception thrown by [OrderService].
class OrderServiceException implements Exception {
  /// Creates an [OrderServiceException] with a displayable [message].
  const OrderServiceException(this.message);

  final String message;

  @override
  String toString() => message;
}
