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

Future<void> _seedFiveCategoryProducts(FakeFirebaseFirestore firestore) async {
  final products = firestore.collection('products');
  await products.doc('p1').set({
    'name': 'AquaPure RO+UV 8L Purifier',
    'category': 'Purifiers',
    'description': 'Wall mounted RO+UV water purifier.',
    'imageUrl': '',
    'retailPrice': 12500,
    'wholesalePrice': 9500,
    'stock': 15,
  });
  await products.doc('p2').set({
    'name': 'ChillPure Hot & Cold Dispenser',
    'category': 'Dispensers',
    'description': 'Floor standing water dispenser.',
    'imageUrl': '',
    'retailPrice': 9500,
    'wholesalePrice': 7200,
    'stock': 12,
  });
  await products.doc('p3').set({
    'name': 'Kemflo 100 GPD Booster Pump',
    'category': 'Pumps',
    'description': '24V DC diaphragm pressure pump.',
    'imageUrl': '',
    'retailPrice': 2200,
    'wholesalePrice': 1650,
    'stock': 30,
  });
  await products.doc('p4').set({
    'name': 'PureSpun Sediment Filter',
    'category': 'Filters',
    'description': '5-micron spun polypropylene cartridge.',
    'imageUrl': '',
    'retailPrice': 250,
    'wholesalePrice': 180,
    'stock': 80,
  });
  await products.doc('p5').set({
    'name': 'VoltSafe 24V SMPS Adapter',
    'category': 'Spares',
    'description': 'Power supply adapter for domestic units.',
    'imageUrl': '',
    'retailPrice': 600,
    'wholesalePrice': 450,
    'stock': 0,
  });
}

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

Widget _wrapWithProviders({
  required AuthProvider authProvider,
  required FakeFirebaseFirestore firestore,
  required Widget home,
}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
      ChangeNotifierProvider<CartProvider>(create: (_) => CartProvider()),
      Provider<ProductService>(
        create: (_) => ProductService(firestore: firestore),
      ),
    ],
    child: MaterialApp(home: home),
  );
}

void main() {
  group('Product catalog QA & edge-case tests (fake_cloud_firestore)', () {
    testWidgets(
      '1. Seed 5 sample products (one per category) and verify catalog grid shows all 5',
      (tester) async {
        final firestore = FakeFirebaseFirestore();
        await _seedFiveCategoryProducts(firestore);
        final authProvider = await _signedInAuth(
          firestore: firestore,
          uid: 'cust-1',
          role: 'customer',
        );
        addTearDown(authProvider.dispose);

        await tester.pumpWidget(
          _wrapWithProviders(
            authProvider: authProvider,
            firestore: firestore,
            home: const CustomerCatalogScreen(),
          ),
        );
        await tester.pumpAndSettle();

        // Scroll slightly if needed so all 5 cards are built in GridView.
        expect(find.text('AquaPure RO+UV 8L Purifier'), findsOneWidget);
        expect(find.text('ChillPure Hot & Cold Dispenser'), findsOneWidget);
        expect(find.text('Kemflo 100 GPD Booster Pump'), findsOneWidget);
        expect(find.text('PureSpun Sediment Filter'), findsOneWidget);

        await tester.scrollUntilVisible(
          find.text('VoltSafe 24V SMPS Adapter'),
          200,
          scrollable: find.byType(Scrollable).last,
        );
        expect(find.text('VoltSafe 24V SMPS Adapter'), findsOneWidget);
      },
    );

    test('2. Product.fromFirestore handles price stored as int and as double without crashing', () async {
      final firestore = FakeFirebaseFirestore();
      await firestore.collection('products').doc('int-doc').set({
        'name': 'Int Price Purifier',
        'retailPrice': 12000,
        'wholesalePrice': 9000,
        'stock': 10,
      });
      await firestore.collection('products').doc('double-doc').set({
        'name': 'Double Price Purifier',
        'retailPrice': 12000.0,
        'wholesalePrice': 9000.5,
        'stock': 10,
      });

      final intDoc = await firestore
          .collection('products')
          .doc('int-doc')
          .get();
      final doubleDoc = await firestore
          .collection('products')
          .doc('double-doc')
          .get();

      final pInt = Product.fromFirestore(intDoc);
      final pDouble = Product.fromFirestore(doubleDoc);

      expect(pInt.retailPrice, 12000.0);
      expect(pInt.wholesalePrice, 9000.0);
      expect(pDouble.retailPrice, 12000.0);
      expect(pDouble.wholesalePrice, 9000.5);
    });

    testWidgets(
      '3. Product with missing imageUrl shows a placeholder icon instead of crashing',
      (tester) async {
        final firestore = FakeFirebaseFirestore();
        await firestore.collection('products').doc('no-img').set({
          'name': 'No Image Purifier',
          'category': 'Purifiers',
          'retailPrice': 10000,
          'wholesalePrice': 8000,
          'stock': 5,
        });
        final doc = await firestore.collection('products').doc('no-img').get();
        final product = Product.fromFirestore(doc);

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SizedBox(
                width: 220,
                height: 280,
                child: ProductCard(
                  product: product,
                  userRole: UserRole.customer,
                  onTap: () {},
                ),
              ),
            ),
          ),
        );

        expect(find.byIcon(Icons.water_drop_outlined), findsOneWidget);
      },
    );

    test(
      '4. Product with missing description shows empty string, not null',
      () async {
        final firestore = FakeFirebaseFirestore();
        await firestore.collection('products').doc('no-desc').set({
          'name': 'Minimal Purifier',
          'retailPrice': 5000,
          'wholesalePrice': 4000,
          'stock': 10,
        });

        final doc = await firestore.collection('products').doc('no-desc').get();
        final product = Product.fromFirestore(doc);

        expect(product.description, '');
        expect(product.description, isNot('null'));
      },
    );

    testWidgets(
      '5. Customer sees retailPrice and dealer sees wholesalePrice on both ProductCard and ProductDetailScreen',
      (tester) async {
        final firestore = FakeFirebaseFirestore();
        await _seedFiveCategoryProducts(firestore);

        final customerAuth = await _signedInAuth(
          firestore: firestore,
          uid: 'cust-1',
          role: 'customer',
        );
        addTearDown(customerAuth.dispose);

        await tester.pumpWidget(
          _wrapWithProviders(
            authProvider: customerAuth,
            firestore: firestore,
            home: const CustomerCatalogScreen(),
          ),
        );
        await tester.pumpAndSettle();

        // Customer sees retailPrice on ProductCard
        expect(find.text('₹12,500'), findsOneWidget);
        expect(find.text('₹9,500'), findsOneWidget); // FrostFlow retailPrice
        expect(find.text('Wholesale'), findsNothing);

        // Customer sees retailPrice on ProductDetailScreen
        await tester.tap(find.text('AquaPure RO+UV 8L Purifier'));
        await tester.pumpAndSettle();
        expect(find.byType(ProductDetailScreen), findsOneWidget);
        expect(find.text('₹12,500'), findsOneWidget);
        expect(find.text('Wholesale Price'), findsNothing);

        // Pop detail screen before switching to the dealer session.
        await tester.pageBack();
        await tester.pumpAndSettle();

        // Dealer sees wholesalePrice on ProductCard and ProductDetailScreen
        final dealerAuth = await _signedInAuth(
          firestore: firestore,
          uid: 'deal-1',
          role: 'dealer',
        );
        addTearDown(dealerAuth.dispose);

        await tester.pumpWidget(
          _wrapWithProviders(
            authProvider: dealerAuth,
            firestore: firestore,
            home: const CustomerCatalogScreen(),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('₹9,500'), findsOneWidget); // AquaPure wholesalePrice
        expect(find.text('₹12,500'), findsNothing);

        await tester.tap(find.text('AquaPure RO+UV 8L Purifier'));
        await tester.pumpAndSettle();
        expect(find.byType(ProductDetailScreen), findsOneWidget);
        expect(find.text('₹9,500'), findsOneWidget);
        expect(find.text('Wholesale Price'), findsOneWidget);
        expect(find.text('₹12,500'), findsNothing);
      },
    );

    test('6. Price formatting shows rupee symbol and thousand separators (e.g. ₹12,500)', () {
      expect(Product.formatPrice(12500), '₹12,500');
      expect(Product.formatPrice(950), '₹950');
      expect(Product.formatPrice(125000), '₹1,25,000');
      expect(Product.formatPrice(1499.5), '₹1,499.50');
    });

    testWidgets(
      '7. Out-of-stock product (stock = 0) shows Out of Stock and disables Add to Cart button',
      (tester) async {
        final firestore = FakeFirebaseFirestore();
        await firestore.collection('users').doc('cust-1').set({
          'name': 'Customer',
          'email': 'c@example.com',
          'role': 'customer',
          'approved': true,
        });
        final authProvider = await _signedInAuth(
          firestore: firestore,
          uid: 'cust-1',
          role: 'customer',
        );
        addTearDown(authProvider.dispose);

        const outOfStock = Product(
          id: 'p5',
          name: 'VoltSafe 24V SMPS Adapter',
          category: 'Spares',
          description: 'Power supply adapter.',
          imageUrl: '',
          retailPrice: 600,
          wholesalePrice: 450,
          stock: 0,
        );

        await tester.pumpWidget(
          _wrapWithProviders(
            authProvider: authProvider,
            firestore: firestore,
            home: const ProductDetailScreen(product: outOfStock),
          ),
        );
        await tester.pumpAndSettle();

        // Both the status chip and the disabled button show 'Out of Stock'.
        expect(find.text('Out of Stock'), findsNWidgets(2));
        final addButton = tester.widget<FilledButton>(
          find.byType(FilledButton),
        );
        expect(addButton.onPressed, isNull);
      },
    );

    testWidgets('8. Search for RO returns only products with RO in the name', (
      tester,
    ) async {
      final firestore = FakeFirebaseFirestore();
      await _seedFiveCategoryProducts(firestore);
      final authProvider = await _signedInAuth(
        firestore: firestore,
        uid: 'cust-1',
        role: 'customer',
      );
      addTearDown(authProvider.dispose);

      await tester.pumpWidget(
        _wrapWithProviders(
          authProvider: authProvider,
          firestore: firestore,
          home: const CustomerCatalogScreen(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'RO');
      await tester.pumpAndSettle();

      expect(find.text('AquaPure RO+UV 8L Purifier'), findsOneWidget);
      expect(find.text('ChillPure Hot & Cold Dispenser'), findsNothing);
      expect(find.text('Kemflo 100 GPD Booster Pump'), findsNothing);
      expect(find.text('PureSpun Sediment Filter'), findsNothing);
      expect(find.text('VoltSafe 24V SMPS Adapter'), findsNothing);
    });

    testWidgets(
      '9. Selecting a category chip then clearing it shows all products again',
      (tester) async {
        final firestore = FakeFirebaseFirestore();
        await _seedFiveCategoryProducts(firestore);
        final authProvider = await _signedInAuth(
          firestore: firestore,
          uid: 'cust-1',
          role: 'customer',
        );
        addTearDown(authProvider.dispose);

        await tester.pumpWidget(
          _wrapWithProviders(
            authProvider: authProvider,
            firestore: firestore,
            home: const CustomerCatalogScreen(),
          ),
        );
        await tester.pumpAndSettle();

        // Select 'Pumps'
        await tester.tap(find.widgetWithText(ChoiceChip, 'Pumps'));
        await tester.pumpAndSettle();
        expect(find.byType(ProductCard), findsOneWidget);
        expect(find.text('Kemflo 100 GPD Booster Pump'), findsOneWidget);

        // Clear by tapping the selected 'Pumps' chip again (or 'All')
        await tester.tap(find.widgetWithText(ChoiceChip, 'Pumps'));
        await tester.pumpAndSettle();

        expect(find.text('AquaPure RO+UV 8L Purifier'), findsOneWidget);
        await tester.scrollUntilVisible(
          find.text('VoltSafe 24V SMPS Adapter'),
          200,
          scrollable: find.byType(Scrollable).last,
        );
        expect(find.text('VoltSafe 24V SMPS Adapter'), findsOneWidget);
      },
    );

    testWidgets(
      '10. Scrolling a grid of 50 products does not throw overflow errors',
      (tester) async {
        tester.view.physicalSize = const Size(400, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final firestore = FakeFirebaseFirestore();
        final categories = kProductCategories;
        for (var i = 1; i <= 50; i++) {
          await firestore.collection('products').doc('prod-$i').set({
            'name': 'AquaPure RO+UV Model $i Wall Mount Purifier',
            'category': categories[(i - 1) % categories.length],
            'description': 'Multi-stage purification system #$i.',
            'imageUrl': '',
            'retailPrice': 10000 + i * 100,
            'wholesalePrice': 7500 + i * 75,
            'stock': 20,
          });
        }

        final authProvider = await _signedInAuth(
          firestore: firestore,
          uid: 'cust-1',
          role: 'customer',
        );
        addTearDown(authProvider.dispose);

        await tester.pumpWidget(
          _wrapWithProviders(
            authProvider: authProvider,
            firestore: firestore,
            home: const CustomerCatalogScreen(),
          ),
        );
        await tester.pumpAndSettle();

        final gridScrollable = find.byType(Scrollable).last;
        await tester.scrollUntilVisible(
          find.text('AquaPure RO+UV Model 50 Wall Mount Purifier'),
          400,
          scrollable: gridScrollable,
        );
        await tester.pumpAndSettle();

        expect(
          find.text('AquaPure RO+UV Model 50 Wall Mount Purifier'),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      },
    );
  });
}
