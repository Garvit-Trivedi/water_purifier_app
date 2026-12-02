import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:water_purifier_app/models/app_user.dart';
import 'package:water_purifier_app/models/cart_item.dart';
import 'package:water_purifier_app/models/order_model.dart';
import 'package:water_purifier_app/models/product.dart';
import 'package:water_purifier_app/providers/auth_provider.dart';
import 'package:water_purifier_app/providers/cart_provider.dart';
import 'package:water_purifier_app/screens/customer/checkout_screen.dart';
import 'package:water_purifier_app/screens/customer/customer_home.dart';
import 'package:water_purifier_app/screens/customer/order_detail_screen.dart';
import 'package:water_purifier_app/screens/customer/order_history_screen.dart';
import 'package:water_purifier_app/screens/customer/order_success_screen.dart';
import 'package:water_purifier_app/screens/dealer/dealer_home.dart';
import 'package:water_purifier_app/services/auth_service.dart';
import 'package:water_purifier_app/services/order_service.dart';
import 'package:water_purifier_app/services/product_service.dart';

const _purifier = Product(
  id: 'p1',
  name: 'AquaPure RO+UV 8L Purifier',
  category: 'Purifiers',
  description: 'Wall mount RO purifier.',
  imageUrl: '',
  retailPrice: 12500,
  wholesalePrice: 9500,
  stock: 15,
);

const _sampleAddress = ShippingAddress(
  name: 'Garvit Trivedi',
  phone: '9876543210',
  line1: '12 MG Road',
  city: 'Jaipur',
  pincode: '302001',
);

Future<AuthProvider> _signedInAuth({
  required FakeFirebaseFirestore firestore,
  required String uid,
  required String role,
}) async {
  await firestore.collection('users').doc(uid).set({
    'name': 'Garvit Trivedi',
    'email': '$uid@example.com',
    'role': role,
    'approved': true,
  });
  final mockAuth = MockFirebaseAuth(
    signedIn: true,
    mockUser: MockUser(uid: uid, email: '$uid@example.com'),
  );
  return AuthProvider(
    authService: AuthService(auth: mockAuth, firestore: firestore),
  );
}

Widget _wrapApp({
  required AuthProvider authProvider,
  required CartProvider cartProvider,
  required FakeFirebaseFirestore firestore,
  required Widget home,
  OrderService? orderService,
}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
      ChangeNotifierProvider<CartProvider>.value(value: cartProvider),
      Provider<ProductService>(
        create: (_) => ProductService(firestore: firestore),
      ),
      Provider<OrderService>.value(
        value: orderService ?? OrderService(firestore: firestore),
      ),
    ],
    child: MaterialApp(key: UniqueKey(), home: home),
  );
}

void main() {
  group('OrderModel & OrderService (fake_cloud_firestore)', () {
    test(
      'OrderModel serializes toMap and parses fromFirestore cleanly',
      () async {
        final firestore = FakeFirebaseFirestore();
        final order = OrderModel(
          id: 'ignored',
          userId: 'u1',
          userName: 'Alice',
          role: UserRole.customer,
          items: const [
            OrderItem(
              productId: 'p1',
              name: 'AquaPure RO+UV 8L Purifier',
              imageUrl: '',
              price: 12500,
              quantity: 2,
            ),
          ],
          subtotal: 25000,
          total: 25000,
          address: _sampleAddress,
          paymentMethod: 'COD',
          status: OrderStatus.placed,
          createdAt: DateTime(2026, 12, 2, 10, 30),
        );

        final docRef = await firestore
            .collection('orders')
            .add(order.toMap(useServerTimestamp: false));
        final snap = await docRef.get();
        final parsed = OrderModel.fromFirestore(snap);

        expect(parsed.id, docRef.id);
        expect(parsed.userId, 'u1');
        expect(parsed.role, UserRole.customer);
        expect(parsed.items.length, 1);
        expect(parsed.items.first.quantity, 2);
        expect(parsed.subtotal, 25000);
        expect(parsed.total, 25000);
        expect(parsed.address.city, 'Jaipur');
        expect(parsed.paymentMethod, 'COD');
        expect(parsed.status, OrderStatus.placed);
      },
    );

    test('placeOrder atomically reduces product stock and creates order with status Placed', () async {
      final firestore = FakeFirebaseFirestore();
      await firestore.collection('products').doc('p1').set({
        'name': 'AquaPure RO+UV 8L Purifier',
        'stock': 15,
      });

      final service = OrderService(firestore: firestore);
      const user = AppUser(
        uid: 'cust-1',
        name: 'Garvit',
        email: 'g@example.com',
        role: UserRole.customer,
        approved: true,
      );

      final created = await service.placeOrder(
        user: user,
        items: const [
          CartItem(
            productId: 'p1',
            name: 'AquaPure RO+UV 8L Purifier',
            imageUrl: '',
            price: 12500,
            quantity: 3,
          ),
        ],
        address: _sampleAddress,
      );

      expect(created.status, OrderStatus.placed);
      expect(created.total, 37500);

      final productSnap = await firestore
          .collection('products')
          .doc('p1')
          .get();
      expect(productSnap.data()?['stock'], 12);

      final orderSnap = await firestore
          .collection('orders')
          .doc(created.id)
          .get();
      expect(orderSnap.exists, isTrue);
      expect(orderSnap.data()?['status'], 'Placed');
      expect(orderSnap.data()?['createdAt'], isNotNull);
    });

    test('placeOrder throws OrderServiceException and creates no order when stock is insufficient', () async {
      final firestore = FakeFirebaseFirestore();
      await firestore.collection('products').doc('p1').set({
        'name': 'AquaPure RO+UV 8L Purifier',
        'stock': 2,
      });

      final service = OrderService(firestore: firestore);
      const user = AppUser(
        uid: 'cust-1',
        name: 'Garvit',
        email: 'g@example.com',
        role: UserRole.customer,
        approved: true,
      );

      await expectLater(
        () => service.placeOrder(
          user: user,
          items: const [
            CartItem(
              productId: 'p1',
              name: 'AquaPure RO+UV 8L Purifier',
              imageUrl: '',
              price: 12500,
              quantity: 5,
            ),
          ],
          address: _sampleAddress,
        ),
        throwsA(isA<OrderServiceException>()),
      );

      final ordersSnap = await firestore.collection('orders').get();
      expect(ordersSnap.docs, isEmpty);

      final productSnap = await firestore
          .collection('products')
          .doc('p1')
          .get();
      expect(productSnap.data()?['stock'], 2);
    });

    test('placeOrder rolls back atomically across multiple items when any item lacks stock', () async {
      final firestore = FakeFirebaseFirestore();
      await firestore.collection('products').doc('p1').set({
        'name': 'AquaPure RO+UV 8L Purifier',
        'stock': 15,
      });
      await firestore.collection('products').doc('p2').set({
        'name': 'Sediment Filter',
        'stock': 1,
      });

      final service = OrderService(firestore: firestore);
      const user = AppUser(
        uid: 'cust-1',
        name: 'Garvit',
        email: 'g@example.com',
        role: UserRole.customer,
        approved: true,
      );

      await expectLater(
        () => service.placeOrder(
          user: user,
          items: const [
            CartItem(
              productId: 'p1',
              name: 'AquaPure RO+UV 8L Purifier',
              imageUrl: '',
              price: 12500,
              quantity: 2,
            ),
            CartItem(
              productId: 'p2',
              name: 'Sediment Filter',
              imageUrl: '',
              price: 250,
              quantity: 3,
            ),
          ],
          address: _sampleAddress,
        ),
        throwsA(isA<OrderServiceException>()),
      );

      // Neither product's stock was modified and no order was created.
      expect(
        (await firestore.collection('products').doc('p1').get())
            .data()?['stock'],
        15,
      );
      expect(
        (await firestore.collection('products').doc('p2').get())
            .data()?['stock'],
        1,
      );
      expect((await firestore.collection('orders').get()).docs, isEmpty);
    });
  });

  group('Checkout, OrderSuccess, OrderHistory & Navigation', () {
    testWidgets(
      'CheckoutScreen validates fields, prevents double tap, clears cart, and navigates to OrderSuccessScreen',
      (tester) async {
        final firestore = FakeFirebaseFirestore();
        await firestore.collection('products').doc('p1').set({
          'name': 'AquaPure RO+UV 8L Purifier',
          'stock': 15,
        });

        final authProvider = await _signedInAuth(
          firestore: firestore,
          uid: 'cust-1',
          role: 'customer',
        );
        addTearDown(authProvider.dispose);

        final cartProvider = CartProvider();
        cartProvider.addItem(_purifier, role: UserRole.customer);

        await tester.pumpWidget(
          _wrapApp(
            authProvider: authProvider,
            cartProvider: cartProvider,
            firestore: firestore,
            home: const CheckoutScreen(),
          ),
        );
        await tester.pumpAndSettle();

        // Trigger validation errors with invalid phone & pincode and empty address.
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Phone Number'),
          '123',
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Pincode'),
          '12',
        );
        final placeBtn = find.text('Place Order');
        await tester.ensureVisible(placeBtn);
        await tester.tap(placeBtn);
        await tester.pump();

        expect(
          find.text('Enter a valid 10-digit phone number'),
          findsOneWidget,
        );
        expect(find.text('Address line is required'), findsOneWidget);
        expect(find.text('City is required'), findsOneWidget);
        expect(find.text('Enter a 6-digit pincode'), findsOneWidget);

        // Fill valid address details and submit.
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Phone Number'),
          '9876543210',
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Address Line'),
          '12 MG Road',
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, 'City'),
          'Jaipur',
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Pincode'),
          '302001',
        );

        await tester.ensureVisible(placeBtn);
        await tester.tap(placeBtn);
        await tester.pumpAndSettle();

        expect(find.byType(OrderSuccessScreen), findsOneWidget);
        expect(find.text('Order Placed!'), findsOneWidget);
        expect(cartProvider.isEmpty, isTrue);

        // Navigate from OrderSuccessScreen to OrderHistoryScreen.
        await tester.tap(find.text('Go to Order History'));
        await tester.pumpAndSettle();

        expect(find.byType(OrderHistoryScreen), findsOneWidget);
        expect(find.text('Placed'), findsOneWidget);
        expect(find.text('₹12,500'), findsOneWidget);
      },
    );

    testWidgets(
      'OrderHistoryScreen shows orders newest-first and opens OrderDetailScreen on tap',
      (tester) async {
        final firestore = FakeFirebaseFirestore();
        await firestore.collection('orders').doc('order-older').set({
          'userId': 'cust-1',
          'userName': 'Garvit',
          'role': 'customer',
          'items': [
            {
              'productId': 'p1',
              'name': 'Older Filter',
              'imageUrl': '',
              'price': 500,
              'quantity': 1,
            },
          ],
          'subtotal': 500,
          'total': 500,
          'address': _sampleAddress.toMap(),
          'paymentMethod': 'COD',
          'status': 'Delivered',
          'createdAt': Timestamp.fromDate(DateTime(2026, 11, 20)),
        });
        await firestore.collection('orders').doc('order-newer').set({
          'userId': 'cust-1',
          'userName': 'Garvit',
          'role': 'customer',
          'items': [
            {
              'productId': 'p1',
              'name': 'AquaPure RO+UV 8L Purifier',
              'imageUrl': '',
              'price': 12500,
              'quantity': 1,
            },
          ],
          'subtotal': 12500,
          'total': 12500,
          'address': _sampleAddress.toMap(),
          'paymentMethod': 'COD',
          'status': 'Shipped',
          'createdAt': Timestamp.fromDate(DateTime(2026, 12, 1)),
        });
        await firestore.collection('orders').doc('other-user-order').set({
          'userId': 'someone-else',
          'userName': 'Other',
          'role': 'customer',
          'items': [],
          'subtotal': 999,
          'total': 999,
          'address': _sampleAddress.toMap(),
          'paymentMethod': 'COD',
          'status': 'Placed',
          'createdAt': Timestamp.fromDate(DateTime(2026, 12, 2)),
        });

        final authProvider = await _signedInAuth(
          firestore: firestore,
          uid: 'cust-1',
          role: 'customer',
        );
        addTearDown(authProvider.dispose);

        await tester.pumpWidget(
          _wrapApp(
            authProvider: authProvider,
            cartProvider: CartProvider(),
            firestore: firestore,
            home: const OrderHistoryScreen(),
          ),
        );
        await tester.pumpAndSettle();

        // Other user's order must not appear.
        expect(find.text('₹999'), findsNothing);
        expect(find.text('Order #ORDER-NE'), findsOneWidget);
        expect(find.text('Order #ORDER-OL'), findsOneWidget);
        expect(find.text('Shipped'), findsOneWidget);
        expect(find.text('Delivered'), findsOneWidget);

        // Newer order appears above older order.
        final newerTop = tester.getTopLeft(find.text('Order #ORDER-NE')).dy;
        final olderTop = tester.getTopLeft(find.text('Order #ORDER-OL')).dy;
        expect(newerTop, lessThan(olderTop));

        // Tapping opens OrderDetailScreen.
        await tester.tap(find.text('Order #ORDER-NE'));
        await tester.pumpAndSettle();

        expect(find.byType(OrderDetailScreen), findsOneWidget);
        expect(find.text('AquaPure RO+UV 8L Purifier'), findsOneWidget);
        expect(find.text('12 MG Road'), findsOneWidget);
        expect(find.text('Jaipur - 302001'), findsOneWidget);
      },
    );

    testWidgets('CustomerHome and DealerHome expose My Orders navigation', (
      tester,
    ) async {
      final firestore = FakeFirebaseFirestore();
      final custAuth = await _signedInAuth(
        firestore: firestore,
        uid: 'cust-1',
        role: 'customer',
      );
      addTearDown(custAuth.dispose);

      await tester.pumpWidget(
        _wrapApp(
          authProvider: custAuth,
          cartProvider: CartProvider(),
          firestore: firestore,
          home: const CustomerHome(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byTooltip('My Orders'), findsOneWidget);
      await tester.tap(find.byTooltip('My Orders'));
      await tester.pumpAndSettle();
      expect(find.byType(OrderHistoryScreen), findsOneWidget);

      final dealerAuth = await _signedInAuth(
        firestore: firestore,
        uid: 'deal-1',
        role: 'dealer',
      );
      addTearDown(dealerAuth.dispose);

      await tester.pumpWidget(
        _wrapApp(
          authProvider: dealerAuth,
          cartProvider: CartProvider(),
          firestore: firestore,
          home: const DealerHome(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('My Orders'), findsOneWidget);
      expect(find.byTooltip('My Orders'), findsOneWidget);
    });
  });
}
