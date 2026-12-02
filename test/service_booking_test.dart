import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:water_purifier_app/models/app_user.dart';
import 'package:water_purifier_app/models/service_request.dart';
import 'package:water_purifier_app/providers/auth_provider.dart';
import 'package:water_purifier_app/providers/cart_provider.dart';
import 'package:water_purifier_app/screens/customer/customer_home.dart';
import 'package:water_purifier_app/screens/customer/my_services_screen.dart';
import 'package:water_purifier_app/screens/customer/service_booking_screen.dart';
import 'package:water_purifier_app/screens/dealer/dealer_home.dart';
import 'package:water_purifier_app/services/auth_service.dart';
import 'package:water_purifier_app/services/order_service.dart';
import 'package:water_purifier_app/services/product_service.dart';
import 'package:water_purifier_app/services/service_request_service.dart';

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
  required FakeFirebaseFirestore firestore,
  required Widget home,
  ServiceRequestService? serviceRequestService,
}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
      ChangeNotifierProvider<CartProvider>(create: (_) => CartProvider()),
      Provider<ProductService>(
        create: (_) => ProductService(firestore: firestore),
      ),
      Provider<OrderService>(create: (_) => OrderService(firestore: firestore)),
      Provider<ServiceRequestService>.value(
        value:
            serviceRequestService ??
            ServiceRequestService(firestore: firestore),
      ),
    ],
    child: MaterialApp(key: UniqueKey(), home: home),
  );
}

void main() {
  group('ServiceRequest model & ServiceRequestService', () {
    test(
      'fromFirestore handles missing fields and explicit null dates safely',
      () async {
        final firestore = FakeFirebaseFirestore();
        await firestore.collection('services').doc('partial').set({
          'userId': 'u1',
          'productName': null,
          'preferredDate': null,
          'createdAt': null,
        });

        final snap = await firestore
            .collection('services')
            .doc('partial')
            .get();
        final parsed = ServiceRequest.fromFirestore(snap);

        expect(parsed.id, 'partial');
        expect(parsed.userId, 'u1');
        expect(parsed.userName, '');
        expect(parsed.productName, '');
        expect(parsed.issueType, '');
        expect(parsed.description, '');
        expect(parsed.phone, '');
        expect(parsed.address, '');
        expect(parsed.preferredDate, isNull);
        expect(parsed.createdAt, isNull);
        expect(parsed.status, ServiceRequestStatus.pending);

        // Also verify an entirely empty document parses without crashing.
        await firestore.collection('services').doc('empty').set({});
        final emptySnap = await firestore
            .collection('services')
            .doc('empty')
            .get();
        final parsedEmpty = ServiceRequest.fromFirestore(emptySnap);
        expect(parsedEmpty.id, 'empty');
        expect(parsedEmpty.preferredDate, isNull);
        expect(parsedEmpty.status, ServiceRequestStatus.pending);
      },
    );

    test('createRequest writes status Pending with correct userId, and streamUserRequests returns only current user docs newest first', () async {
      final firestore = FakeFirebaseFirestore();
      final service = ServiceRequestService(firestore: firestore);
      const user = AppUser(
        uid: 'cust-1',
        name: 'Garvit',
        email: 'g@example.com',
        role: UserRole.customer,
        approved: true,
      );

      final tomorrow = DateTime.now().add(const Duration(days: 2));

      // Reject non-future dates.
      await expectLater(
        () => service.createRequest(
          user: user,
          productName: 'AquaPure RO',
          issueType: 'Repair',
          description: 'Low flow',
          preferredDate: DateTime.now(),
          phone: '9876543210',
          address: '12 MG Road',
        ),
        throwsA(isA<ServiceRequestException>()),
      );

      final created = await service.createRequest(
        user: user,
        productName: 'AquaPure RO',
        issueType: 'Filter Change',
        description: 'Annual cartridge swap',
        preferredDate: tomorrow,
        phone: '9876543210',
        address: '12 MG Road, Jaipur',
      );

      final doc = await firestore.collection('services').doc(created.id).get();
      expect(doc.exists, isTrue);
      expect(doc.data()?['userId'], 'cust-1');
      expect(doc.data()?['userName'], 'Garvit');
      expect(doc.data()?['status'], 'Pending');
      expect(doc.data()?['createdAt'], isNotNull);

      // Seed an older and middle request for cust-1, plus another user's request.
      await firestore.collection('services').doc('oldest').set({
        'userId': 'cust-1',
        'userName': 'Garvit',
        'productName': 'Oldest RO',
        'issueType': 'Installation',
        'description': 'Wall mount',
        'preferredDate': Timestamp.fromDate(tomorrow),
        'phone': '9876543210',
        'address': '12 MG Road',
        'status': 'Completed',
        'createdAt': Timestamp.fromDate(DateTime(2026, 1, 1)),
      });
      await firestore.collection('services').doc('middle').set({
        'userId': 'cust-1',
        'userName': 'Garvit',
        'productName': 'Middle RO',
        'issueType': 'Repair',
        'description': 'Filter housing leak',
        'preferredDate': Timestamp.fromDate(tomorrow),
        'phone': '9876543210',
        'address': '12 MG Road',
        'status': 'In Progress',
        'createdAt': Timestamp.fromDate(DateTime(2026, 6, 15)),
      });
      await firestore.collection('services').doc('other-user').set({
        'userId': 'other',
        'productName': 'Other RO',
        'issueType': 'Repair',
        'status': 'Pending',
        'createdAt': Timestamp.fromDate(DateTime(2026, 12, 2)),
      });

      final streamed = await service.streamUserRequests('cust-1').first;
      expect(streamed.length, 3);
      expect(streamed.every((r) => r.userId == 'cust-1'), isTrue);
      expect(streamed.any((r) => r.productName == 'Other RO'), isFalse);
      expect(streamed.map((r) => r.productName).toList(), [
        'AquaPure RO',
        'Middle RO',
        'Oldest RO',
      ]);
    });
  });

  group('ServiceBookingScreen, MyServicesScreen & CustomerHome navigation', () {
    testWidgets(
      'ServiceBookingScreen validates all fields, submits, shows SnackBar, and opens MyServicesScreen',
      (tester) async {
        final firestore = FakeFirebaseFirestore();
        final authProvider = await _signedInAuth(
          firestore: firestore,
          uid: 'cust-1',
          role: 'customer',
        );
        addTearDown(authProvider.dispose);

        await tester.pumpWidget(
          _wrapApp(
            authProvider: authProvider,
            firestore: firestore,
            home: const ServiceBookingScreen(),
          ),
        );
        await tester.pumpAndSettle();

        // Trigger validation errors on empty form.
        final submitFinder = find.text('Submit Service Request');
        await tester.ensureVisible(submitFinder);
        await tester.tap(submitFinder);
        await tester.pump();

        expect(find.text('Product name is required'), findsOneWidget);
        expect(find.text('Please select an issue type'), findsOneWidget);
        expect(find.text('Description is required'), findsOneWidget);
        expect(find.text('Please choose a preferred date'), findsOneWidget);
        expect(
          find.text('Enter a valid 10-digit phone number'),
          findsOneWidget,
        );
        expect(find.text('Address is required'), findsOneWidget);

        // Fill valid form fields.
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Product Name'),
          'AquaPure RO+UV 8L Purifier',
        );
        final dropdownFinder = find.byType(DropdownButtonFormField<String>);
        await tester.ensureVisible(dropdownFinder);
        await tester.tap(dropdownFinder);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Filter Change').last);
        await tester.pumpAndSettle();

        await tester.enterText(
          find.widgetWithText(TextFormField, 'Description'),
          'Need sediment and carbon filter replacement.',
        );

        // Open date picker and accept default tomorrow date.
        await tester.ensureVisible(
          find.widgetWithText(TextFormField, 'Preferred Date'),
        );
        await tester.tap(find.widgetWithText(TextFormField, 'Preferred Date'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('OK'));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.widgetWithText(TextFormField, 'Phone Number'),
          '9876543210',
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Service Address'),
          '12 MG Road, Jaipur',
        );

        await tester.ensureVisible(submitFinder);
        await tester.tap(submitFinder);
        await tester.pumpAndSettle();

        expect(find.text('Service request submitted!'), findsOneWidget);
        expect(find.byType(MyServicesScreen), findsOneWidget);
        expect(find.text('AquaPure RO+UV 8L Purifier'), findsOneWidget);
        expect(find.text('Pending'), findsOneWidget);
      },
    );

    testWidgets(
      'MyServicesScreen shows empty state with Book Service button and renders status chips',
      (tester) async {
        final firestore = FakeFirebaseFirestore();
        final authProvider = await _signedInAuth(
          firestore: firestore,
          uid: 'cust-1',
          role: 'customer',
        );
        addTearDown(authProvider.dispose);

        await tester.pumpWidget(
          _wrapApp(
            authProvider: authProvider,
            firestore: firestore,
            home: const MyServicesScreen(),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('No service requests yet'), findsOneWidget);
        expect(find.text('Book Service'), findsOneWidget);

        // Seed requests with all 3 statuses.
        final future = DateTime.now().add(const Duration(days: 5));
        await firestore.collection('services').doc('s1').set({
          'userId': 'cust-1',
          'productName': 'Purifier A',
          'issueType': 'Installation',
          'description': 'New install',
          'preferredDate': Timestamp.fromDate(future),
          'phone': '9876543210',
          'address': 'Jaipur',
          'status': 'Pending',
          'createdAt': Timestamp.fromDate(DateTime(2026, 12, 2)),
        });
        await firestore.collection('services').doc('s2').set({
          'userId': 'cust-1',
          'productName': 'Purifier B',
          'issueType': 'Repair',
          'description': 'Leak check',
          'preferredDate': Timestamp.fromDate(future),
          'phone': '9876543210',
          'address': 'Jaipur',
          'status': 'In Progress',
          'createdAt': Timestamp.fromDate(DateTime(2026, 12, 1)),
        });
        await firestore.collection('services').doc('s3').set({
          'userId': 'cust-1',
          'productName': 'Purifier C',
          'issueType': 'Annual Maintenance',
          'description': 'AMC service',
          'preferredDate': Timestamp.fromDate(future),
          'phone': '9876543210',
          'address': 'Jaipur',
          'status': 'Completed',
          'createdAt': Timestamp.fromDate(DateTime(2026, 11, 20)),
        });

        await tester.pumpAndSettle();

        expect(find.text('Purifier A'), findsOneWidget);
        expect(find.text('Purifier B'), findsOneWidget);
        expect(find.text('Purifier C'), findsOneWidget);
        expect(find.text('Pending'), findsOneWidget);
        expect(find.text('In Progress'), findsOneWidget);
        expect(find.text('Completed'), findsOneWidget);
      },
    );

    testWidgets(
      'CustomerHome has Book Service and My Services navigation, DealerHome does not',
      (tester) async {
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
            firestore: firestore,
            home: const CustomerHome(),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Book Service'), findsOneWidget);
        expect(find.text('My Services'), findsOneWidget);

        final dealerAuth = await _signedInAuth(
          firestore: firestore,
          uid: 'deal-1',
          role: 'dealer',
        );
        addTearDown(dealerAuth.dispose);

        await tester.pumpWidget(
          _wrapApp(
            authProvider: dealerAuth,
            firestore: firestore,
            home: const DealerHome(),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Book Service'), findsNothing);
        expect(find.text('My Services'), findsNothing);
      },
    );
  });
}
