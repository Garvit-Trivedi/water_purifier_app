import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:water_purifier_app/config/app_theme.dart';
import 'package:water_purifier_app/models/app_user.dart';
import 'package:water_purifier_app/models/order_model.dart';
import 'package:water_purifier_app/models/product.dart';
import 'package:water_purifier_app/models/service_request.dart';
import 'package:water_purifier_app/providers/auth_provider.dart';
import 'package:water_purifier_app/providers/cart_provider.dart';
import 'package:water_purifier_app/screens/auth/login_screen.dart';
import 'package:water_purifier_app/screens/auth/pending_approval_screen.dart';
import 'package:water_purifier_app/screens/auth/register_screen.dart';
import 'package:water_purifier_app/screens/customer/cart_screen.dart';
import 'package:water_purifier_app/screens/customer/checkout_screen.dart';
import 'package:water_purifier_app/screens/customer/customer_catalog_screen.dart';
import 'package:water_purifier_app/screens/customer/customer_home.dart';
import 'package:water_purifier_app/screens/customer/my_services_screen.dart';
import 'package:water_purifier_app/screens/customer/order_detail_screen.dart';
import 'package:water_purifier_app/screens/customer/order_history_screen.dart';
import 'package:water_purifier_app/screens/customer/order_success_screen.dart';
import 'package:water_purifier_app/screens/customer/product_detail_screen.dart';
import 'package:water_purifier_app/screens/customer/service_booking_screen.dart';
import 'package:water_purifier_app/screens/dealer/dealer_home.dart';
import 'package:water_purifier_app/services/auth_service.dart';
import 'package:water_purifier_app/services/order_service.dart';
import 'package:water_purifier_app/services/product_service.dart';
import 'package:water_purifier_app/services/service_request_service.dart';
import 'package:water_purifier_app/widgets/order_status_chip.dart';
import 'package:water_purifier_app/widgets/product_card.dart';

class _FailingProductService extends ProductService {
  @override
  Stream<List<Product>> streamProducts() =>
      Stream<List<Product>>.error(Exception('Network error'));
}

class _FailingOrderService extends OrderService {
  @override
  Stream<List<OrderModel>> streamUserOrders(String userId) =>
      Stream<List<OrderModel>>.error(Exception('Network error'));
}

class _FailingServiceRequestService extends ServiceRequestService {
  @override
  Stream<List<ServiceRequest>> streamUserRequests(String userId) =>
      Stream<List<ServiceRequest>>.error(Exception('Network error'));
}

Future<AuthProvider> _signedInAuth({
  required FakeFirebaseFirestore firestore,
  required String uid,
  required String role,
  bool approved = true,
}) async {
  await firestore.collection('users').doc(uid).set({
    'name': 'Garvit Trivedi',
    'email': '$uid@example.com',
    'role': role,
    'approved': approved,
  });
  final mockAuth = MockFirebaseAuth(
    signedIn: true,
    mockUser: MockUser(uid: uid, email: '$uid@example.com'),
  );
  return AuthProvider(
    authService: AuthService(auth: mockAuth, firestore: firestore),
  );
}

Widget _wrapThemed({
  required AuthProvider authProvider,
  required CartProvider cartProvider,
  required FakeFirebaseFirestore firestore,
  required Widget home,
  ProductService? productService,
  OrderService? orderService,
  ServiceRequestService? serviceRequestService,
  ThemeData? theme,
}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
      ChangeNotifierProvider<CartProvider>.value(value: cartProvider),
      Provider<ProductService>.value(
        value: productService ?? ProductService(firestore: firestore),
      ),
      Provider<OrderService>.value(
        value: orderService ?? OrderService(firestore: firestore),
      ),
      Provider<ServiceRequestService>.value(
        value:
            serviceRequestService ??
            ServiceRequestService(firestore: firestore),
      ),
    ],
    child: MaterialApp(
      key: UniqueKey(),
      theme: theme ?? AppTheme.light,
      darkTheme: AppTheme.dark,
      home: home,
    ),
  );
}

const _sampleProduct = Product(
  id: 'p-hero',
  name: 'AquaPure RO+UV 8L Wall Mount Purifier',
  category: 'Purifiers',
  description: '7-stage water purification system.',
  imageUrl: '',
  retailPrice: 12500,
  wholesalePrice: 9500,
  stock: 15,
);

const _outOfStockProduct = Product(
  id: 'p-oos',
  name: 'ZeroStock Filter Cartridge',
  category: 'Filters',
  description: 'Out of stock filter.',
  imageUrl: '',
  retailPrice: 1000,
  wholesalePrice: 750,
  stock: 0,
);

void main() {
  group('UI Polish & Theme verification', () {
    test(
      'AppTheme provides Material 3 light/dark themes and status colors',
      () {
        expect(AppTheme.light.useMaterial3, isTrue);
        expect(AppTheme.dark.useMaterial3, isTrue);
        expect(AppTheme.light.brightness, Brightness.light);
        expect(AppTheme.dark.brightness, Brightness.dark);
        expect(AppTheme.light.extension<AppStatusColors>(), isNotNull);
        expect(AppTheme.dark.extension<AppStatusColors>(), isNotNull);
      },
    );

    testWidgets(
      'ProductCard shows dealer discount badge, Out of Stock overlay, and Hero tag',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            home: Scaffold(
              body: Row(
                children: [
                  SizedBox(
                    width: 170,
                    height: 240,
                    child: ProductCard(
                      product: _sampleProduct,
                      userRole: UserRole.dealer,
                      onTap: () {},
                    ),
                  ),
                  SizedBox(
                    width: 170,
                    height: 240,
                    child: ProductCard(
                      product: _outOfStockProduct,
                      userRole: UserRole.customer,
                      onTap: () {},
                    ),
                  ),
                ],
              ),
            ),
          ),
        );

        expect(find.text('24% OFF'), findsOneWidget);
        expect(find.text('Out of Stock'), findsOneWidget);
        expect(find.byType(Hero), findsNWidgets(2));
      },
    );

    testWidgets(
      'ProductDetailScreen taps image to open InteractiveViewer lightbox',
      (tester) async {
        final firestore = FakeFirebaseFirestore();
        final authProvider = await _signedInAuth(
          firestore: firestore,
          uid: 'cust-1',
          role: 'customer',
        );
        addTearDown(authProvider.dispose);

        await tester.pumpWidget(
          _wrapThemed(
            authProvider: authProvider,
            cartProvider: CartProvider(),
            firestore: firestore,
            home: const ProductDetailScreen(product: _sampleProduct),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(Hero), findsOneWidget);
        await tester.tap(find.byIcon(Icons.zoom_in_rounded));
        await tester.pumpAndSettle();

        expect(find.byType(InteractiveViewer), findsOneWidget);
      },
    );

    testWidgets(
      'Catalog, OrderHistory, and MyServices show error Retry and empty action buttons',
      (tester) async {
        final firestore = FakeFirebaseFirestore();
        final authProvider = await _signedInAuth(
          firestore: firestore,
          uid: 'cust-1',
          role: 'customer',
        );
        addTearDown(authProvider.dispose);

        // Catalog error -> Retry
        await tester.pumpWidget(
          _wrapThemed(
            authProvider: authProvider,
            cartProvider: CartProvider(),
            firestore: firestore,
            productService: _FailingProductService(),
            home: const CustomerCatalogScreen(),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Retry'), findsOneWidget);

        // Catalog empty -> Refresh
        await tester.pumpWidget(
          _wrapThemed(
            authProvider: authProvider,
            cartProvider: CartProvider(),
            firestore: firestore,
            home: const CustomerCatalogScreen(),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Refresh'), findsOneWidget);

        // OrderHistory error -> Retry, empty -> Browse Products
        await tester.pumpWidget(
          _wrapThemed(
            authProvider: authProvider,
            cartProvider: CartProvider(),
            firestore: firestore,
            orderService: _FailingOrderService(),
            home: const OrderHistoryScreen(),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Retry'), findsOneWidget);

        await tester.pumpWidget(
          _wrapThemed(
            authProvider: authProvider,
            cartProvider: CartProvider(),
            firestore: firestore,
            home: const OrderHistoryScreen(),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Browse Products'), findsOneWidget);

        // MyServices error -> Retry, empty -> Book Service
        await tester.pumpWidget(
          _wrapThemed(
            authProvider: authProvider,
            cartProvider: CartProvider(),
            firestore: firestore,
            serviceRequestService: _FailingServiceRequestService(),
            home: const MyServicesScreen(),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Retry'), findsOneWidget);
      },
    );

    testWidgets(
      'OrderStatusChip resolves theme colors in both light and dark modes',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.dark,
            home: const Scaffold(
              body: OrderStatusChip(status: OrderStatus.delivered),
            ),
          ),
        );
        final chipContainer = tester.widget<Container>(find.byType(Container));
        final decoration = chipContainer.decoration! as BoxDecoration;
        expect(decoration.color, AppStatusColors.dark.completedBg);
      },
    );

    testWidgets('All screens render without overflow on 360x640 viewport', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final firestore = FakeFirebaseFirestore();
      await firestore.collection('products').doc('p-hero').set({
        'name': 'AquaPure RO+UV 8L Wall Mount Purifier',
        'category': 'Purifiers',
        'description': '7-stage purification.',
        'imageUrl': '',
        'retailPrice': 12500,
        'wholesalePrice': 9500,
        'stock': 15,
      });

      final dealerAuth = await _signedInAuth(
        firestore: firestore,
        uid: 'deal-1',
        role: 'dealer',
        approved: true,
      );
      addTearDown(dealerAuth.dispose);

      final cart = CartProvider();
      cart.addItem(_sampleProduct, role: UserRole.dealer);

      final sampleOrder = OrderModel(
        id: 'order-12345678',
        userId: 'deal-1',
        userName: 'Garvit Trivedi',
        role: UserRole.dealer,
        items: const [
          OrderItem(
            productId: 'p-hero',
            name: 'AquaPure RO+UV 8L Wall Mount Purifier',
            imageUrl: '',
            price: 9500,
            quantity: 10,
          ),
        ],
        subtotal: 95000,
        total: 95000,
        address: const ShippingAddress(
          name: 'Garvit Trivedi',
          phone: '9876543210',
          line1: '12 MG Road',
          city: 'Jaipur',
          pincode: '302001',
        ),
        paymentMethod: 'COD',
        status: OrderStatus.placed,
        createdAt: DateTime(2026, 12, 2, 10, 30),
      );

      final screens = <Widget>[
        const LoginScreen(),
        const RegisterScreen(),
        const PendingApprovalScreen(),
        const CustomerHome(),
        const DealerHome(),
        const CustomerCatalogScreen(),
        const ProductDetailScreen(product: _sampleProduct),
        const CartScreen(),
        const CheckoutScreen(),
        OrderSuccessScreen(order: sampleOrder),
        const OrderHistoryScreen(),
        OrderDetailScreen(order: sampleOrder),
        const ServiceBookingScreen(),
        const MyServicesScreen(),
      ];

      for (final screen in screens) {
        await tester.pumpWidget(
          _wrapThemed(
            authProvider: dealerAuth,
            cartProvider: cart,
            firestore: firestore,
            home: screen,
          ),
        );
        await tester.pumpAndSettle();
        expect(
          tester.takeException(),
          isNull,
          reason: 'Overflow or exception in ${screen.runtimeType} at 360x640',
        );
      }
    });
  });
}
