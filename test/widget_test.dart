import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:water_purifier_app/models/app_user.dart';
import 'package:water_purifier_app/models/product.dart';
import 'package:water_purifier_app/providers/auth_provider.dart';
import 'package:water_purifier_app/screens/auth/auth_gate.dart';
import 'package:water_purifier_app/screens/auth/login_screen.dart';
import 'package:water_purifier_app/screens/auth/pending_approval_screen.dart';
import 'package:water_purifier_app/screens/auth/register_screen.dart';
import 'package:water_purifier_app/screens/customer/customer_catalog_screen.dart';
import 'package:water_purifier_app/screens/customer/customer_home.dart';
import 'package:water_purifier_app/screens/customer/product_detail_screen.dart';
import 'package:water_purifier_app/screens/dealer/dealer_home.dart';
import 'package:water_purifier_app/services/auth_service.dart';
import 'package:water_purifier_app/services/product_service.dart';

class _FakeAuthService implements AuthService {
  final StreamController<User?> _controller =
      StreamController<User?>.broadcast();

  User? _currentUser;
  AppUser? nextProfile;

  @override
  Stream<User?> get authStateChanges => _controller.stream;

  @override
  User? get currentUser => _currentUser;

  @override
  Future<AppUser?> getUserData(String uid) async => nextProfile;

  @override
  Future<UserCredential> login({
    required String email,
    required String password,
  }) {
    throw UnimplementedError();
  }

  @override
  Future<void> logout() async {
    _currentUser = null;
    _controller.add(null);
  }

  @override
  Future<AppUser> register({
    required String name,
    required String email,
    required String password,
    required UserRole role,
  }) async {
    return AppUser(
      uid: 'test-uid',
      name: name,
      email: email,
      role: role,
      approved: role == UserRole.customer,
    );
  }

  void dispose() => _controller.close();
}

class _FakeProductService implements ProductService {
  _FakeProductService([this._items = const []]);

  final List<Product> _items;

  @override
  Stream<List<Product>> streamProducts() => Stream<List<Product>>.value(_items);
}

class _FakeUser implements User {
  _FakeUser(this._uid);

  final String _uid;

  @override
  String get uid => _uid;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _TestAuthProvider extends AuthProvider {
  _TestAuthProvider({
    required _FakeAuthService service,
    User? initialUser,
    AppUser? initialProfile,
  })  : _testUser = initialUser,
        _testAppUser = initialProfile,
        super(authService: service);

  final User? _testUser;
  final AppUser? _testAppUser;

  @override
  User? get user => _testUser;

  @override
  AppUser? get appUser => _testAppUser;

  @override
  bool get isLoadingProfile => false;
}

Widget _wrapWithProviders(
  AuthProvider authProvider,
  Widget child, {
  ProductService? productService,
}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
      Provider<ProductService>.value(
        value: productService ?? _FakeProductService(),
      ),
    ],
    child: MaterialApp(home: child),
  );
}

const _sampleProducts = [
  Product(
    id: 'p1',
    name: 'AquaPure RO+UV',
    category: 'Purifiers',
    description: '7-stage RO+UV purifier with mineralizer.',
    imageUrl: '',
    retailPrice: 14999,
    wholesalePrice: 11200,
    stock: 8,
  ),
  Product(
    id: 'p2',
    name: 'Sediment Cartridge',
    category: 'Filters',
    description: '5-micron spun sediment filter.',
    imageUrl: '',
    retailPrice: 450,
    wholesalePrice: 280,
    stock: 0,
  ),
];

void main() {
  testWidgets('AuthGate shows LoginScreen when logged out', (tester) async {
    final service = _FakeAuthService();
    addTearDown(service.dispose);
    final provider = _TestAuthProvider(service: service);

    await tester.pumpWidget(_wrapWithProviders(provider, const AuthGate()));

    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.text('Sign In'), findsOneWidget);
  });

  testWidgets('AuthGate routes customer to CustomerHome catalog',
      (tester) async {
    final service = _FakeAuthService();
    addTearDown(service.dispose);
    final provider = _TestAuthProvider(
      service: service,
      initialUser: _FakeUser('u1'),
      initialProfile: const AppUser(
        uid: 'u1',
        name: 'Alice',
        email: 'alice@example.com',
        role: UserRole.customer,
        approved: true,
      ),
    );

    await tester.pumpWidget(_wrapWithProviders(provider, const AuthGate()));

    expect(find.byType(CustomerHome), findsOneWidget);
    expect(find.byType(CustomerCatalogScreen), findsOneWidget);
    expect(find.text('PureFlow Shop'), findsOneWidget);
  });

  testWidgets('AuthGate routes unapproved dealer to PendingApprovalScreen',
      (tester) async {
    final service = _FakeAuthService();
    addTearDown(service.dispose);
    final provider = _TestAuthProvider(
      service: service,
      initialUser: _FakeUser('d1'),
      initialProfile: const AppUser(
        uid: 'd1',
        name: 'Bob',
        email: 'bob@example.com',
        role: UserRole.dealer,
        approved: false,
      ),
    );

    await tester.pumpWidget(_wrapWithProviders(provider, const AuthGate()));

    expect(find.byType(PendingApprovalScreen), findsOneWidget);
    expect(find.text('Approval Pending'), findsOneWidget);
    expect(find.text('Log Out'), findsOneWidget);
  });

  testWidgets('AuthGate routes approved dealer to DealerHome', (tester) async {
    final service = _FakeAuthService();
    addTearDown(service.dispose);
    final provider = _TestAuthProvider(
      service: service,
      initialUser: _FakeUser('d2'),
      initialProfile: const AppUser(
        uid: 'd2',
        name: 'Carol',
        email: 'carol@example.com',
        role: UserRole.dealer,
        approved: true,
      ),
    );

    await tester.pumpWidget(_wrapWithProviders(provider, const AuthGate()));

    expect(find.byType(DealerHome), findsOneWidget);
    expect(find.text('Welcome, Carol'), findsOneWidget);
  });

  testWidgets('RegisterScreen toggles Customer and Dealer role selector',
      (tester) async {
    final service = _FakeAuthService();
    addTearDown(service.dispose);
    final provider = _TestAuthProvider(service: service);

    await tester.pumpWidget(
      _wrapWithProviders(provider, const RegisterScreen()),
    );

    expect(find.text('Register as Customer'), findsOneWidget);

    await tester.tap(find.text('Dealer'));
    await tester.pump();

    expect(find.text('Register as Dealer'), findsOneWidget);
    expect(
      find.textContaining('require admin approval'),
      findsOneWidget,
    );
  });

  testWidgets(
      'Catalog shows retail prices for customer, filters by category and search, and opens ProductDetailScreen',
      (tester) async {
    final service = _FakeAuthService();
    addTearDown(service.dispose);
    final provider = _TestAuthProvider(
      service: service,
      initialUser: _FakeUser('u1'),
      initialProfile: const AppUser(
        uid: 'u1',
        name: 'Alice',
        email: 'alice@example.com',
        role: UserRole.customer,
        approved: true,
      ),
    );

    await tester.pumpWidget(
      _wrapWithProviders(
        provider,
        const CustomerCatalogScreen(),
        productService: _FakeProductService(_sampleProducts),
      ),
    );
    await tester.pump();

    expect(find.text('AquaPure RO+UV'), findsOneWidget);
    expect(find.text('₹14999'), findsOneWidget);
    expect(find.text('Sediment Cartridge'), findsOneWidget);
    expect(find.text('₹450'), findsOneWidget);

    // Filter by category chip.
    await tester.tap(find.widgetWithText(ChoiceChip, 'Filters'));
    await tester.pump();
    expect(find.text('AquaPure RO+UV'), findsNothing);
    expect(find.text('Sediment Cartridge'), findsOneWidget);

    // Reset to All and filter by search query.
    await tester.tap(find.widgetWithText(ChoiceChip, 'All'));
    await tester.pump();
    await tester.enterText(find.byType(TextField), 'AquaPure');
    await tester.pump();
    expect(find.text('AquaPure RO+UV'), findsOneWidget);
    expect(find.text('Sediment Cartridge'), findsNothing);

    // Navigate to ProductDetailScreen and tap Add to Cart.
    await tester.tap(find.text('AquaPure RO+UV'));
    await tester.pumpAndSettle();

    expect(find.byType(ProductDetailScreen), findsOneWidget);
    expect(find.text('In Stock (8)'), findsOneWidget);
    await tester.tap(find.text('Add to Cart'));
    await tester.pump();
    expect(find.text('Added "AquaPure RO+UV" to cart'), findsOneWidget);
  });

  testWidgets('Catalog shows wholesale prices for dealer users',
      (tester) async {
    final service = _FakeAuthService();
    addTearDown(service.dispose);
    final provider = _TestAuthProvider(
      service: service,
      initialUser: _FakeUser('d2'),
      initialProfile: const AppUser(
        uid: 'd2',
        name: 'Carol',
        email: 'carol@example.com',
        role: UserRole.dealer,
        approved: true,
      ),
    );

    await tester.pumpWidget(
      _wrapWithProviders(
        provider,
        const CustomerCatalogScreen(),
        productService: _FakeProductService(_sampleProducts),
      ),
    );
    await tester.pump();

    expect(find.text('Wholesale Catalog'), findsOneWidget);
    expect(find.text('₹11200'), findsOneWidget);
    expect(find.text('₹280'), findsOneWidget);
    expect(find.text('Wholesale'), findsNWidgets(2));
  });
}
