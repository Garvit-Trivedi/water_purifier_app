import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:water_purifier_app/models/app_user.dart';
import 'package:water_purifier_app/providers/auth_provider.dart';
import 'package:water_purifier_app/providers/cart_provider.dart';
import 'package:water_purifier_app/screens/auth/auth_gate.dart';
import 'package:water_purifier_app/screens/auth/login_screen.dart';
import 'package:water_purifier_app/screens/auth/pending_approval_screen.dart';
import 'package:water_purifier_app/screens/auth/register_screen.dart';
import 'package:water_purifier_app/screens/customer/customer_home.dart';
import 'package:water_purifier_app/screens/dealer/dealer_home.dart';
import 'package:water_purifier_app/services/auth_service.dart';
import 'package:water_purifier_app/services/product_service.dart';

/// Extends [MockFirebaseAuth] to enforce stored password verification during tests.
class _PasswordCheckingMockAuth extends MockFirebaseAuth {
  _PasswordCheckingMockAuth();

  final Map<String, String> _passwords = {};

  @override
  Future<UserCredential> createUserWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    _passwords[email] = password;
    return super.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
  }

  @override
  Future<UserCredential> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    final storedPassword = _passwords[email];
    if (storedPassword == null) {
      throw FirebaseAuthException(
        code: 'user-not-found',
        message: 'No user found for that email.',
      );
    }
    if (storedPassword != password) {
      throw FirebaseAuthException(
        code: 'wrong-password',
        message: 'Wrong password provided for that user.',
      );
    }
    return super.signInWithEmailAndPassword(email: email, password: password);
  }
}

Widget _wrapApp({
  required AuthProvider authProvider,
  required FirebaseFirestore firestore,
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
  group('AuthService (fake_cloud_firestore + firebase_auth_mocks)', () {
    test('1. Registering as customer saves users/{uid} with role=customer and approved=true', () async {
      final mockAuth = _PasswordCheckingMockAuth();
      final fakeFirestore = FakeFirebaseFirestore();
      final authService = AuthService(auth: mockAuth, firestore: fakeFirestore);

      final user = await authService.register(
        name: 'Alice Customer',
        email: 'alice@example.com',
        password: 'password123',
        role: UserRole.customer,
      );

      final doc = await fakeFirestore.collection('users').doc(user.uid).get();
      expect(doc.exists, isTrue);
      expect(doc.data()?['name'], 'Alice Customer');
      expect(doc.data()?['email'], 'alice@example.com');
      expect(doc.data()?['role'], 'customer');
      expect(doc.data()?['approved'], isTrue);
      expect(doc.data()?['createdAt'], isNotNull);
    });

    test('2. Registering as dealer saves users/{uid} with role=dealer and approved=false', () async {
      final mockAuth = _PasswordCheckingMockAuth();
      final fakeFirestore = FakeFirebaseFirestore();
      final authService = AuthService(auth: mockAuth, firestore: fakeFirestore);

      final user = await authService.register(
        name: 'Bob Dealer',
        email: 'bob@example.com',
        password: 'password123',
        role: UserRole.dealer,
      );

      final doc = await fakeFirestore.collection('users').doc(user.uid).get();
      expect(doc.exists, isTrue);
      expect(doc.data()?['role'], 'dealer');
      expect(doc.data()?['approved'], isFalse);
    });

    test('3. Login with correct credentials succeeds; wrong password throws AuthServiceException', () async {
      final mockAuth = _PasswordCheckingMockAuth();
      final fakeFirestore = FakeFirebaseFirestore();
      final authService = AuthService(auth: mockAuth, firestore: fakeFirestore);

      await authService.register(
        name: 'Alice',
        email: 'alice@example.com',
        password: 'secret123',
        role: UserRole.customer,
      );
      await authService.logout();

      final credential = await authService.login(
        email: 'alice@example.com',
        password: 'secret123',
      );
      expect(credential.user?.email, 'alice@example.com');

      await expectLater(
        () => authService.login(
          email: 'alice@example.com',
          password: 'wrong-password',
        ),
        throwsA(isA<AuthServiceException>()),
      );
    });

    test('4. getUserData returns correct role and approved values', () async {
      final mockAuth = MockFirebaseAuth();
      final fakeFirestore = FakeFirebaseFirestore();
      final authService = AuthService(auth: mockAuth, firestore: fakeFirestore);

      await fakeFirestore.collection('users').doc('cust-1').set({
        'name': 'Customer One',
        'email': 'c1@example.com',
        'role': 'customer',
        'approved': true,
      });
      await fakeFirestore.collection('users').doc('deal-1').set({
        'name': 'Dealer One',
        'email': 'd1@example.com',
        'role': 'dealer',
        'approved': false,
      });

      final customer = await authService.getUserData('cust-1');
      expect(customer, isNotNull);
      expect(customer!.role, UserRole.customer);
      expect(customer.approved, isTrue);

      final dealer = await authService.getUserData('deal-1');
      expect(dealer, isNotNull);
      expect(dealer!.role, UserRole.dealer);
      expect(dealer.approved, isFalse);

      expect(await authService.getUserData('missing-uid'), isNull);
    });
  });

  group('AuthGate & RegisterScreen widget tests', () {
    testWidgets('5. AuthGate shows LoginScreen when logged out', (
      tester,
    ) async {
      final mockAuth = MockFirebaseAuth(signedIn: false);
      final fakeFirestore = FakeFirebaseFirestore();
      final authProvider = AuthProvider(
        authService: AuthService(auth: mockAuth, firestore: fakeFirestore),
      );
      addTearDown(authProvider.dispose);

      await tester.pumpWidget(
        _wrapApp(
          authProvider: authProvider,
          firestore: fakeFirestore,
          home: const AuthGate(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(LoginScreen), findsOneWidget);
    });

    testWidgets('6. AuthGate shows CustomerHome for a customer', (
      tester,
    ) async {
      final mockUser = MockUser(uid: 'cust-1', email: 'c1@example.com');
      final mockAuth = MockFirebaseAuth(signedIn: true, mockUser: mockUser);
      final fakeFirestore = FakeFirebaseFirestore();
      await fakeFirestore.collection('users').doc('cust-1').set({
        'name': 'Alice',
        'email': 'c1@example.com',
        'role': 'customer',
        'approved': true,
      });

      final authProvider = AuthProvider(
        authService: AuthService(auth: mockAuth, firestore: fakeFirestore),
      );
      addTearDown(authProvider.dispose);

      await tester.pumpWidget(
        _wrapApp(
          authProvider: authProvider,
          firestore: fakeFirestore,
          home: const AuthGate(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(CustomerHome), findsOneWidget);
    });

    testWidgets('7. AuthGate shows DealerHome for an approved dealer', (
      tester,
    ) async {
      final mockUser = MockUser(uid: 'deal-ok', email: 'd@example.com');
      final mockAuth = MockFirebaseAuth(signedIn: true, mockUser: mockUser);
      final fakeFirestore = FakeFirebaseFirestore();
      await fakeFirestore.collection('users').doc('deal-ok').set({
        'name': 'Approved Dealer',
        'email': 'd@example.com',
        'role': 'dealer',
        'approved': true,
      });

      final authProvider = AuthProvider(
        authService: AuthService(auth: mockAuth, firestore: fakeFirestore),
      );
      addTearDown(authProvider.dispose);

      await tester.pumpWidget(
        _wrapApp(
          authProvider: authProvider,
          firestore: fakeFirestore,
          home: const AuthGate(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(DealerHome), findsOneWidget);
    });

    testWidgets(
      '8. AuthGate shows PendingApprovalScreen for an unapproved dealer',
      (tester) async {
        final mockUser = MockUser(uid: 'deal-wait', email: 'dw@example.com');
        final mockAuth = MockFirebaseAuth(signedIn: true, mockUser: mockUser);
        final fakeFirestore = FakeFirebaseFirestore();
        await fakeFirestore.collection('users').doc('deal-wait').set({
          'name': 'Pending Dealer',
          'email': 'dw@example.com',
          'role': 'dealer',
          'approved': false,
        });

        final authProvider = AuthProvider(
          authService: AuthService(auth: mockAuth, firestore: fakeFirestore),
        );
        addTearDown(authProvider.dispose);

        await tester.pumpWidget(
          _wrapApp(
            authProvider: authProvider,
            firestore: fakeFirestore,
            home: const AuthGate(),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(PendingApprovalScreen), findsOneWidget);
        expect(find.text('Log Out'), findsOneWidget);
      },
    );

    testWidgets(
      '9. RegisterScreen shows validation errors for empty name, invalid email, and short password',
      (tester) async {
        final mockAuth = MockFirebaseAuth(signedIn: false);
        final fakeFirestore = FakeFirebaseFirestore();
        final authProvider = AuthProvider(
          authService: AuthService(auth: mockAuth, firestore: fakeFirestore),
        );
        addTearDown(authProvider.dispose);

        await tester.pumpWidget(
          _wrapApp(
            authProvider: authProvider,
            firestore: fakeFirestore,
            home: const RegisterScreen(),
          ),
        );

        // Enter invalid email and short password while leaving name empty.
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Email'),
          'not-an-email',
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Password'),
          '12345',
        );

        await tester.ensureVisible(find.text('Register as Customer'));
        await tester.tap(find.text('Register as Customer'));
        await tester.pump();

        expect(find.text('Name is required'), findsOneWidget);
        expect(find.text('Enter a valid email'), findsOneWidget);
        expect(
          find.text('Password must be at least 6 characters'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'QA: Double-tapping Register button while submitting triggers only one registration',
      (tester) async {
        final mockAuth = _SlowRegisterMockAuth();
        final fakeFirestore = FakeFirebaseFirestore();
        final authProvider = AuthProvider(
          authService: AuthService(auth: mockAuth, firestore: fakeFirestore),
        );
        addTearDown(authProvider.dispose);

        await tester.pumpWidget(
          _wrapApp(
            authProvider: authProvider,
            firestore: fakeFirestore,
            home: const RegisterScreen(),
          ),
        );

        await tester.enterText(
          find.widgetWithText(TextFormField, 'Full Name'),
          'Alice',
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Email'),
          'alice@example.com',
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Password'),
          'secret123',
        );

        final buttonFinder = find.text('Register as Customer');
        await tester.ensureVisible(buttonFinder);
        await tester.tap(buttonFinder);
        await tester.pump();

        // While submitting, calling register again must be ignored.
        final secondAttempt = await authProvider.register(
          name: 'Alice',
          email: 'alice@example.com',
          password: 'secret123',
          role: UserRole.customer,
        );
        expect(secondAttempt, isFalse);

        await tester.pumpAndSettle();
        expect(mockAuth.createCalls, 1);
      },
    );

    test('QA: UserRole.fromString normalizes case and whitespace', () {
      expect(UserRole.fromString('Dealer'), UserRole.dealer);
      expect(UserRole.fromString(' dealer '), UserRole.dealer);
      expect(UserRole.fromString(null), UserRole.customer);
    });
  });
}

class _SlowRegisterMockAuth extends MockFirebaseAuth {
  int createCalls = 0;

  @override
  Future<UserCredential> createUserWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    createCalls++;
    await Future<void>.delayed(const Duration(milliseconds: 50));
    return super.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
  }
}
