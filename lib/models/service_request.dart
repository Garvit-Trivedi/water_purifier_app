import 'package:cloud_firestore/cloud_firestore.dart';

import '../config/constants.dart';

/// Standard issue types selectable in [ServiceBookingScreen].
const List<String> kServiceIssueTypes = AppIssueTypes.all;

/// Lifecycle status values persisted in `services/{id}.status`.
enum ServiceRequestStatus {
  pending(AppServiceStatus.pending),
  inProgress(AppServiceStatus.inProgress),
  completed(AppServiceStatus.completed);

  const ServiceRequestStatus(this.label);

  final String label;

  /// Parses a Firestore status string safely, defaulting to [pending].
  static ServiceRequestStatus fromString(dynamic raw) {
    final normalized = raw is String ? raw.trim().toLowerCase() : '';
    return ServiceRequestStatus.values.firstWhere(
      (s) => s.label.toLowerCase() == normalized,
      orElse: () => ServiceRequestStatus.pending,
    );
  }
}

/// Maintenance / installation booking stored in Firestore `services` collection.
class ServiceRequest {
  const ServiceRequest({
    required this.id,
    required this.userId,
    required this.userName,
    required this.productName,
    required this.issueType,
    required this.description,
    required this.preferredDate,
    required this.phone,
    required this.address,
    required this.status,
    this.createdAt,
  });

  final String id;
  final String userId;
  final String userName;
  final String productName;
  final String issueType;
  final String description;
  final DateTime? preferredDate;
  final String phone;
  final String address;
  final ServiceRequestStatus status;
  final DateTime? createdAt;

  /// Serializes this service request for Firestore persistence.
  Map<String, dynamic> toMap({bool useServerTimestamp = true}) {
    return {
      'userId': userId,
      'userName': userName,
      'productName': productName.trim(),
      'issueType': issueType.trim(),
      'description': description.trim(),
      'preferredDate': preferredDate != null
          ? Timestamp.fromDate(preferredDate!)
          : null,
      'phone': phone.trim(),
      'address': address.trim(),
      'status': status.label,
      'createdAt': useServerTimestamp
          ? FieldValue.serverTimestamp()
          : (createdAt != null ? Timestamp.fromDate(createdAt!) : null),
    };
  }

  /// Parses a [ServiceRequest] safely from a Firestore document snapshot,
  /// tolerating null or missing fields.
  factory ServiceRequest.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? <String, dynamic>{};

    return ServiceRequest(
      id: doc.id,
      userId: _parseString(data['userId']),
      userName: _parseString(data['userName']),
      productName: _parseString(data['productName']),
      issueType: _parseString(data['issueType']),
      description: _parseString(data['description']),
      preferredDate: _parseDate(data['preferredDate']),
      phone: _parseString(data['phone']),
      address: _parseString(data['address']),
      status: ServiceRequestStatus.fromString(data['status']),
      createdAt: _parseDate(data['createdAt']),
    );
  }

  static String _parseString(dynamic value) {
    if (value == null) return '';
    return value.toString().trim();
  }

  static DateTime? _parseDate(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return null;
  }
}
