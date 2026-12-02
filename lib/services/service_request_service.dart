import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/app_user.dart';
import '../models/service_request.dart';

/// Handles Firestore persistence and streaming for customer service bookings.
class ServiceRequestService {
  ServiceRequestService({FirebaseFirestore? firestore})
      : _firestoreOverride = firestore;

  final FirebaseFirestore? _firestoreOverride;

  FirebaseFirestore get _db => _firestoreOverride ?? FirebaseFirestore.instance;

  /// Creates a new document in `services` with `status: 'Pending'` and
  /// `createdAt: FieldValue.serverTimestamp()`.
  Future<ServiceRequest> createRequest({
    required AppUser user,
    required String productName,
    required String issueType,
    required String description,
    required DateTime preferredDate,
    required String phone,
    required String address,
  }) async {
    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);
    final chosenDay = DateTime(
      preferredDate.year,
      preferredDate.month,
      preferredDate.day,
    );

    if (!chosenDay.isAfter(todayStart)) {
      throw const ServiceRequestException(
        'Please select a future date for your service visit.',
      );
    }

    try {
      final docRef = _db.collection('services').doc();
      final request = ServiceRequest(
        id: docRef.id,
        userId: user.uid,
        userName: user.name,
        productName: productName.trim(),
        issueType: issueType.trim(),
        description: description.trim(),
        preferredDate: chosenDay,
        phone: phone.trim(),
        address: address.trim(),
        status: ServiceRequestStatus.pending,
        createdAt: now,
      );

      await docRef.set(request.toMap(useServerTimestamp: true));
      return request;
    } on FirebaseException catch (e) {
      throw ServiceRequestException(_mapFirestoreError(e));
    } catch (_) {
      throw const ServiceRequestException(
        'Could not submit your service request. Please try again.',
      );
    }
  }

  /// Streams requests for [userId], sorted newest first by `createdAt` in memory
  /// so no composite Firestore index is required.
  Stream<List<ServiceRequest>> streamUserRequests(String userId) {
    return _db
        .collection('services')
        .where('userId', isEqualTo: userId)
        .snapshots()
        .map((snapshot) {
      final list = snapshot.docs.map(ServiceRequest.fromFirestore).toList();
      list.sort((a, b) {
        if (a.createdAt == null && b.createdAt == null) return 0;
        if (a.createdAt == null) return -1;
        if (b.createdAt == null) return 1;
        return b.createdAt!.compareTo(a.createdAt!);
      });
      return list;
    });
  }

  String _mapFirestoreError(FirebaseException e) {
    switch (e.code) {
      case 'permission-denied':
        return 'You do not have permission to submit or view service requests.';
      case 'unavailable':
      case 'deadline-exceeded':
        return 'Connection issue. Please check your internet and try again.';
      default:
        return 'Could not complete your service request. Please try again.';
    }
  }
}

/// User-friendly exception thrown by [ServiceRequestService].
class ServiceRequestException implements Exception {
  const ServiceRequestException(this.message);

  final String message;

  @override
  String toString() => message;
}

