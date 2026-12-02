import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:water_purifier_app/models/app_user.dart';
import 'package:water_purifier_app/models/product.dart';
import 'package:water_purifier_app/providers/auth_provider.dart';
import 'package:water_purifier_app/providers/cart_provider.dart';
import 'package:water_purifier_app/screens/customer/customer_catalog_screen.dart';
import 'package:water_purifier_app/screens/customer/product_detail_screen.dart';
import 'package:water_purifier_app/services/auth_service.dart';
import 'package:water_purifier_app/services/product_service.dart';
import 'package:water_purifier_app/widgets/product_card.dart';

Future<void> _seedProducts(FakeFirebaseFirestore firestore) async {
  final products = firestore.collection('products');
  await products.doc('p1').set({
    'name': 'AquaPure RO+UV',
    'category': 'Purifiers',
    'description': '7-stage RO+UV water purifier.',
    'imageUrl': '',
    'retailPrice': 15000,
    'wholesalePrice': 11500,
    'stock': 10,
  });
  await products.doc('p2').set({
    'name': 'CoolFlow Dispenser',
    'category': 'Dispensers',
    'description': 'Hot and cold tabletop water dispenser.',
    'imageUrl': '',
    'retailPrice': 8500,
    'wholesalePrice': 6400,
    'stock': 5,
  });
  await products.doc('p3').set({
    'name': 'AquaBoost Booster Pump',
    'category': 'Pumps',
    'description': 'High-pressure 100 GPD RO booster pump.',
    'imageUrl': '',
    'retailPrice': 2200,
    'wholesalePrice': 1500,
    'stock': 12,
  });
  await products.doc('p4').set({
    'name': 'Carbon Block Filter',
    'category': 'Filters',
    'description': 'Activated carbon block cartridge.',
    'imageUrl': '',
    'retailPrice': 600,
    'wholesalePrice': 380,
    'stock': 25,
  });
  await products.doc('p5').set({
    'name': 'Float Valve Kit',
    'category': 'Spares',
    'description': 'Replacement tank float valve spare part.',
    'imageUrl': '',
    'retailPrice': 250,
    'wholesalePrice': 150,
    'stock': 40,
  });
}

Future<AuthProvider> _createSignedInAuthProvider({
  required FakeFirebaseFirestore firestore,
  required String uid,
  required String role,
  required bool approved,
}) async {
  await firestore.collection('users').doc(uid).set({
    'name': 'Test User',
    'email': '$uid@example.com',
    'role': role,
    'approved': approved,
  });
  final mockUser = MockUser(uid: uid, email: '$uid@example.com');
  final mockAuth = MockFirebaseAuth(signedIn: true, mockUser: mockUser);
  return AuthProvider(
    authService: AuthService(auth: mockAuth, firestore: firestore),
  );
}

Widget _wrapCatalog({
  required AuthProvider authProvider,
  required FakeFirebaseFirestore firestore,
}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
      ChangeNotifierProvider<CartProvider>(create: (_) => CartProvider()),
      Provider<ProductService>(
        create: (_) => ProductService(firestore: firestore),
      ),
    ],
    child: const MaterialApp(home: CustomerCatalogScreen()),
  );
}

void main() {
  group('Product model & ProductService (fake_cloud_firestore)', () {
    test('10. Product.fromFirestore parses all fields correctly', () async {
      final fakeFirestore = FakeFirebaseFirestore();
      await fakeFirestore.collection('products').doc('prod-123').set({
        'name': 'PureMax RO',
        'category': 'Purifiers',
        'description': 'Mineral RO system',
        'imageUrl': 'https://example.com/puremax.png',
        'retailPrice': 18999,
        'wholesalePrice': 14250.5,
        'stock': 7,
      });

      final doc = await fakeFirestore
          .collection('products')
          .doc('prod-123')
          .get();
      final product = Product.fromFirestore(doc);

      expect(product.id, 'prod-123');
      expect(product.name, 'PureMax RO');
      expect(product.category, 'Purifiers');
      expect(product.description, 'Mineral RO system');
      expect(product.imageUrl, 'https://example.com/puremax.png');
      expect(product.retailPrice, 18999.0);
      expect(product.wholesalePrice, 14250.5);
      expect(product.stock, 7);
    });

    test(
      '11. ProductService stream returns all products from products collection',
      () async {
        final fakeFirestore = FakeFirebaseFirestore();
        await _seedProducts(fakeFirestore);

        final service = ProductService(firestore: fakeFirestore);
        final products = await service.streamProducts().first;

        expect(products.length, 5);
        expect(
          products.map((p) => p.name),
          containsAll([
            'AquaPure RO+UV',
            'CoolFlow Dispenser',
            'AquaBoost Booster Pump',
            'Carbon Block Filter',
            'Float Valve Kit',
          ]),
        );
      },
    );
  });

  group('ProductCard, Catalog filters & ProductDetailScreen', () {
    testWidgets(
      '12. ProductCard shows retailPrice for customer and wholesalePrice for dealer',
      (tester) async {
        const sample = Product(
          id: 'p1',
          name: 'AquaPure RO+UV',
          category: 'Purifiers',
          description: 'RO purifier',
          imageUrl: '',
          retailPrice: 15000,
          wholesalePrice: 11500,
          stock: 10,
        );

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SizedBox(
                width: 220,
                height: 300,
                child: ProductCard(
                  product: sample,
                  userRole: UserRole.customer,
                  onTap: () {},
                ),
              ),
            ),
          ),
        );
        expect(find.text('₹15,000'), findsOneWidget);
        expect(find.text('₹11,500'), findsNothing);

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SizedBox(
                width: 220,
                height: 300,
                child: ProductCard(
                  product: sample,
                  userRole: UserRole.dealer,
                  onTap: () {},
                ),
              ),
            ),
          ),
        );
        expect(find.text('₹11,500'), findsOneWidget);
        expect(find.text('Wholesale'), findsOneWidget);
        expect(find.text('₹15,000'), findsNothing);
      },
    );

    testWidgets('13. Search bar filters products by name (case-insensitive)', (
      tester,
    ) async {
      final fakeFirestore = FakeFirebaseFirestore();
      await _seedProducts(fakeFirestore);
      final authProvider = await _createSignedInAuthProvider(
        firestore: fakeFirestore,
        uid: 'cust-1',
        role: 'customer',
        approved: true,
      );
      addTearDown(authProvider.dispose);

      await tester.pumpWidget(
        _wrapCatalog(authProvider: authProvider, firestore: fakeFirestore),
      );
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'aquapure');
      await tester.pumpAndSettle();

      expect(find.text('AquaPure RO+UV'), findsOneWidget);
      expect(find.text('CoolFlow Dispenser'), findsNothing);
      expect(find.text('Carbon Block Filter'), findsNothing);
    });

    testWidgets(
      '14. Category chip filters products correctly; All shows everything',
      (tester) async {
        final fakeFirestore = FakeFirebaseFirestore();
        await _seedProducts(fakeFirestore);
        final authProvider = await _createSignedInAuthProvider(
          firestore: fakeFirestore,
          uid: 'cust-1',
          role: 'customer',
          approved: true,
        );
        addTearDown(authProvider.dispose);

        await tester.pumpWidget(
          _wrapCatalog(authProvider: authProvider, firestore: fakeFirestore),
        );
        await tester.pumpAndSettle();

        expect(find.byType(ProductCard), findsNWidgets(5));

        await tester.tap(find.widgetWithText(ChoiceChip, 'Pumps'));
        await tester.pumpAndSettle();
        expect(find.byType(ProductCard), findsOneWidget);
        expect(find.text('AquaBoost Booster Pump'), findsOneWidget);

        await tester.tap(find.widgetWithText(ChoiceChip, 'All'));
        await tester.pumpAndSettle();
        expect(find.byType(ProductCard), findsNWidgets(5));
      },
    );

    testWidgets('15. Search + category filter work together', (tester) async {
      final fakeFirestore = FakeFirebaseFirestore();
      await _seedProducts(fakeFirestore);
      final authProvider = await _createSignedInAuthProvider(
        firestore: fakeFirestore,
        uid: 'cust-1',
        role: 'customer',
        approved: true,
      );
      addTearDown(authProvider.dispose);

      await tester.pumpWidget(
        _wrapCatalog(authProvider: authProvider, firestore: fakeFirestore),
      );
      await tester.pumpAndSettle();

      // Both AquaPure RO+UV (Purifiers) and AquaBoost Booster Pump (Pumps) contain "aqua".
      await tester.enterText(find.byType(TextField), 'aqua');
      await tester.pumpAndSettle();
      expect(find.text('AquaPure RO+UV'), findsOneWidget);
      expect(find.text('AquaBoost Booster Pump'), findsOneWidget);

      // Narrowing with 'Pumps' chip should show only AquaBoost Booster Pump.
      await tester.tap(find.widgetWithText(ChoiceChip, 'Pumps'));
      await tester.pumpAndSettle();
      expect(find.text('AquaPure RO+UV'), findsNothing);
      expect(find.text('AquaBoost Booster Pump'), findsOneWidget);
    });

    testWidgets('16. Empty search result shows No products found message', (
      tester,
    ) async {
      final fakeFirestore = FakeFirebaseFirestore();
      await _seedProducts(fakeFirestore);
      final authProvider = await _createSignedInAuthProvider(
        firestore: fakeFirestore,
        uid: 'cust-1',
        role: 'customer',
        approved: true,
      );
      addTearDown(authProvider.dispose);

      await tester.pumpWidget(
        _wrapCatalog(authProvider: authProvider, firestore: fakeFirestore),
      );
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'nonexistent-xyz');
      await tester.pumpAndSettle();

      expect(find.text('No products found'), findsOneWidget);
    });

    testWidgets(
      '17. Tapping a ProductCard opens ProductDetailScreen with right product',
      (tester) async {
        final fakeFirestore = FakeFirebaseFirestore();
        await _seedProducts(fakeFirestore);
        final authProvider = await _createSignedInAuthProvider(
          firestore: fakeFirestore,
          uid: 'cust-1',
          role: 'customer',
          approved: true,
        );
        addTearDown(authProvider.dispose);

        await tester.pumpWidget(
          _wrapCatalog(authProvider: authProvider, firestore: fakeFirestore),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('AquaPure RO+UV'));
        await tester.pumpAndSettle();

        expect(find.byType(ProductDetailScreen), findsOneWidget);
        expect(find.text('7-stage RO+UV water purifier.'), findsOneWidget);
        expect(find.text('₹15,000'), findsOneWidget);
        expect(find.text('Add to Cart'), findsOneWidget);
      },
    );

    test('QA: Product.fromFirestore safely handles missing, null, int, and string values', () async {
      final fakeFirestore = FakeFirebaseFirestore();
      await fakeFirestore.collection('products').doc('missing-fields').set({
        'name': null,
        'retailPrice': '12999',
        'wholesalePrice': 9500,
        'stock': '4',
      });

      final doc = await fakeFirestore
          .collection('products')
          .doc('missing-fields')
          .get();
      final product = Product.fromFirestore(doc);

      expect(product.name, '');
      expect(product.category, '');
      expect(product.imageUrl, '');
      expect(product.retailPrice, 12999.0);
      expect(product.wholesalePrice, 9500.0);
      expect(product.stock, 4);
    });

    testWidgets(
      'QA: Unapproved dealer cannot view catalog or detail prices directly',
      (tester) async {
        final fakeFirestore = FakeFirebaseFirestore();
        await _seedProducts(fakeFirestore);
        final authProvider = await _createSignedInAuthProvider(
          firestore: fakeFirestore,
          uid: 'unapproved-dealer',
          role: 'dealer',
          approved: false,
        );
        addTearDown(authProvider.dispose);

        await tester.pumpWidget(
          _wrapCatalog(authProvider: authProvider, firestore: fakeFirestore),
        );
        await tester.pumpAndSettle();

        expect(find.text('Catalog Unavailable'), findsOneWidget);
        expect(find.text('₹15000'), findsNothing);
        expect(find.text('₹11500'), findsNothing);
      },
    );
  });
}
