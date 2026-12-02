import 'package:cloud_firestore/cloud_firestore.dart';

import '../config/constants.dart';
import '../models/app_user.dart';
import '../models/service_request.dart';

/// Handles Firestore persistence and streaming for customer service bookings.
class ServiceRequestService {
  /// Creates a [ServiceRequestService] with an optional [FirebaseFirestore] override.
  ServiceRequestService({FirebaseFirestore? firestore})
    : _firestoreOverride = firestore;

  final FirebaseFirestore? _firestoreOverride;

  FirebaseFirestore get _db => _firestoreOverride ?? FirebaseFirestore.instance;

  /// Returns `true` when [date] falls strictly after today's calendar date.
  bool isFutureDate(DateTime date) {
    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);
    final chosenDay = DateTime(date.year, date.month, date.day);
    return chosenDay.isAfter(todayStart);
  }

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
    if (!isFutureDate(preferredDate)) {
      throw const ServiceRequestException(
        'Please select a future date for your service visit.',
      );
    }

    final chosenDay = DateTime(
      preferredDate.year,
      preferredDate.month,
      preferredDate.day,
    );

    try {
      final docRef = _db.collection(AppCollections.services).doc();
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
        createdAt: DateTime.now(),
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
        .collection(AppCollections.services)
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

  /// Converts a Firestore stream [error] into a user-friendly message.
  String friendlyErrorMessage(Object? error) {
    if (error is FirebaseException) {
      return _mapFirestoreError(error);
    }
    return 'Unable to load your service requests right now.';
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
  /// Creates a [ServiceRequestException] with a displayable [message].
  const ServiceRequestException(this.message);

  final String message;

  @override
  String toString() => message;
}
