import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:water_purifier_app/models/app_user.dart';
import 'package:water_purifier_app/models/product.dart';
import 'package:water_purifier_app/providers/auth_provider.dart';
import 'package:water_purifier_app/providers/cart_provider.dart';
import 'package:water_purifier_app/screens/customer/cart_screen.dart';
import 'package:water_purifier_app/screens/customer/customer_home.dart';
import 'package:water_purifier_app/screens/customer/product_detail_screen.dart';
import 'package:water_purifier_app/screens/dealer/dealer_home.dart';
import 'package:water_purifier_app/services/auth_service.dart';
import 'package:water_purifier_app/services/product_service.dart';

const _purifier = Product(
  id: 'p1',
  name: 'AquaPure RO+UV 8L Purifier',
  category: 'Purifiers',
  description: 'Wall mount RO purifier.',
  imageUrl: '',
  retailPrice: 12500,
  wholesalePrice: 9500,
  stock: 12,
);

const _lowStockPurifier = Product(
  id: 'p2',
  name: 'MiniUV Countertop Purifier',
  category: 'Purifiers',
  description: 'Compact countertop purifier.',
  imageUrl: '',
  retailPrice: 7000,
  wholesalePrice: 5400,
  stock: 5,
);

Future<AuthProvider> _signedInAuth({
  required FakeFirebaseFirestore firestore,
  required String uid,
  required String role,
}) async {
  await firestore.collection('users').doc(uid).set({
    'name': 'Test $role',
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
}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
      ChangeNotifierProvider<CartProvider>.value(value: cartProvider),
      Provider<ProductService>(
        create: (_) => ProductService(firestore: firestore),
      ),
    ],
    child: MaterialApp(home: home),
  );
}

void main() {
  group('CartProvider business rules', () {
    test('locks retailPrice for customer (min 1) and wholesalePrice for dealer (min 10)', () {
      final customerCart = CartProvider();
      final addCust = customerCart.addItem(_purifier, role: UserRole.customer);
      expect(addCust.success, isTrue);
      expect(customerCart.totalItems, 1);
      expect(customerCart.items.first.price, 12500);
      expect(customerCart.subtotal, 12500);

      // Even if a different role later increments, locked price remains 12500.
      customerCart.increaseQty(_purifier.id);
      expect(customerCart.items.first.price, 12500);
      expect(customerCart.totalItems, 2);
      expect(customerCart.subtotal, 25000);

      final dealerCart = CartProvider();
      final addDealer = dealerCart.addItem(_purifier, role: UserRole.dealer);
      expect(addDealer.success, isTrue);
      expect(dealerCart.totalItems, 10);
      expect(dealerCart.items.first.price, 9500);
      expect(dealerCart.subtotal, 95000);
    });

    test('blocks adding or increasing beyond product stock', () {
      final cart = CartProvider();
      // Dealer minimum is 10, so stock=5 must be blocked.
      final dealerBlocked = cart.addItem(
        _lowStockPurifier,
        role: UserRole.dealer,
      );
      expect(dealerBlocked.success, isFalse);
      expect(dealerBlocked.message, contains('10'));
      expect(cart.isEmpty, isTrue);

      // Customer can add up to 5 units, 6th is blocked.
      for (var i = 0; i < 5; i++) {
        expect(
          cart.addItem(_lowStockPurifier, role: UserRole.customer).success,
          isTrue,
        );
      }
      expect(cart.totalItems, 5);
      final overStock = cart.addItem(
        _lowStockPurifier,
        role: UserRole.customer,
      );
      expect(overStock.success, isFalse);
      expect(cart.increaseQty(_lowStockPurifier.id).success, isFalse);
      expect(cart.totalItems, 5);
    });

    test('enforces dealer minimum 10 and customer minimum 1 on decreaseQty, plus remove/clear', () {
      final dealerCart = CartProvider();
      dealerCart.addItem(_purifier, role: UserRole.dealer);
      final below10 = dealerCart.decreaseQty(
        _purifier.id,
        role: UserRole.dealer,
      );
      expect(below10.success, isFalse);
      expect(below10.message, contains('10'));
      expect(dealerCart.totalItems, 10);

      dealerCart.increaseQty(_purifier.id);
      expect(dealerCart.totalItems, 11);
      expect(
        dealerCart.decreaseQty(_purifier.id, role: UserRole.dealer).success,
        isTrue,
      );
      expect(dealerCart.totalItems, 10);

      dealerCart.removeItem(_purifier.id);
      expect(dealerCart.isEmpty, isTrue);

      final custCart = CartProvider();
      custCart.addItem(_purifier, role: UserRole.customer);
      final below1 = custCart.decreaseQty(
        _purifier.id,
        role: UserRole.customer,
      );
      expect(below1.success, isFalse);
      expect(custCart.totalItems, 1);

      custCart.clear();
      expect(custCart.isEmpty, isTrue);
    });

    test('preserves locked price on subsequent addItem and computes multi-item subtotal accurately', () {
      final cart = CartProvider();
      // Add purifier at original retail price 12500.
      cart.addItem(_purifier, role: UserRole.customer, quantity: 2);

      // Even if the catalog Product object updates its price later, cart keeps 12500.
      const repricedPurifier = Product(
        id: 'p1',
        name: 'AquaPure RO+UV 8L Purifier',
        category: 'Purifiers',
        description: 'Wall mount RO purifier.',
        imageUrl: '',
        retailPrice: 15000,
        wholesalePrice: 11000,
        stock: 12,
      );
      cart.addItem(repricedPurifier, role: UserRole.customer, quantity: 1);
      cart.addItem(_lowStockPurifier, role: UserRole.customer, quantity: 2);

      expect(cart.items.first.price, 12500);
      expect(cart.totalItems, 5); // 3 * 12500 + 2 * 7000
      expect(cart.subtotal, 3 * 12500 + 2 * 7000);
    });
  });

  group('Cart UI & AppBar integration', () {
    testWidgets(
      'CustomerHome and DealerHome show Cart icon with live badge count',
      (tester) async {
        final firestore = FakeFirebaseFirestore();
        final cartProvider = CartProvider();

        final custAuth = await _signedInAuth(
          firestore: firestore,
          uid: 'cust-1',
          role: 'customer',
        );
        addTearDown(custAuth.dispose);

        await tester.pumpWidget(
          _wrapApp(
            authProvider: custAuth,
            cartProvider: cartProvider,
            firestore: firestore,
            home: const CustomerHome(),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byIcon(Icons.shopping_cart_outlined), findsOneWidget);

        cartProvider.addItem(_purifier, role: UserRole.customer);
        await tester.pump();
        expect(find.text('1'), findsOneWidget);

        // DealerHome AppBar also shows Cart icon with count badge.
        final dealerCart = CartProvider();
        dealerCart.addItem(_purifier, role: UserRole.dealer);
        final dealerAuth = await _signedInAuth(
          firestore: firestore,
          uid: 'deal-1',
          role: 'dealer',
        );
        addTearDown(dealerAuth.dispose);

        await tester.pumpWidget(
          _wrapApp(
            authProvider: dealerAuth,
            cartProvider: dealerCart,
            firestore: firestore,
            home: const DealerHome(),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byIcon(Icons.shopping_cart_outlined), findsOneWidget);
        expect(find.text('10'), findsOneWidget);
      },
    );

    testWidgets(
      'ProductDetailScreen Add to Cart adds item to CartProvider and shows SnackBar',
      (tester) async {
        final firestore = FakeFirebaseFirestore();
        final cartProvider = CartProvider();
        final dealerAuth = await _signedInAuth(
          firestore: firestore,
          uid: 'deal-1',
          role: 'dealer',
        );
        addTearDown(dealerAuth.dispose);

        await tester.pumpWidget(
          _wrapApp(
            authProvider: dealerAuth,
            cartProvider: cartProvider,
            firestore: firestore,
            home: const ProductDetailScreen(product: _purifier),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Add to Cart'));
        await tester.pump();

        expect(cartProvider.totalItems, 10);
        expect(cartProvider.subtotal, 95000);
        expect(
          find.text('Added 10 × "AquaPure RO+UV 8L Purifier" to cart'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'CartScreen shows empty state, +/- controls, dealer min-10 warning, subtotal, and swipe to delete',
      (tester) async {
        final firestore = FakeFirebaseFirestore();
        final cartProvider = CartProvider();
        final dealerAuth = await _signedInAuth(
          firestore: firestore,
          uid: 'deal-1',
          role: 'dealer',
        );
        addTearDown(dealerAuth.dispose);

        await tester.pumpWidget(
          _wrapApp(
            authProvider: dealerAuth,
            cartProvider: cartProvider,
            firestore: firestore,
            home: const CartScreen(),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Your cart is empty'), findsOneWidget);

        cartProvider.addItem(_purifier, role: UserRole.dealer);
        await tester.pumpAndSettle();

        expect(find.text('AquaPure RO+UV 8L Purifier'), findsOneWidget);
        expect(find.text('₹9,500 each'), findsOneWidget);
        expect(find.text('₹95,000'), findsNWidgets(2)); // line total + subtotal
        expect(find.text('Checkout'), findsOneWidget);

        // Tapping '-' at qty 10 shows clear dealer minimum message.
        await tester.tap(find.byIcon(Icons.remove_rounded));
        await tester.pump();
        expect(
          find.textContaining('Minimum quantity for dealers is 10'),
          findsOneWidget,
        );
        expect(cartProvider.totalItems, 10);

        // Tapping '+' increases to 11.
        await tester.tap(find.byIcon(Icons.add_rounded));
        await tester.pump();
        expect(cartProvider.totalItems, 11);

        // Swipe to delete removes the item and returns to empty state.
        await tester.drag(
          find.byKey(const ValueKey<String>('p1')),
          const Offset(-500, 0),
        );
        await tester.pumpAndSettle();
        expect(cartProvider.isEmpty, isTrue);
        expect(find.text('Your cart is empty'), findsOneWidget);
      },
    );
  });
}
