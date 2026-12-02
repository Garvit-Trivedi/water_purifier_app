import 'package:cloud_firestore/cloud_firestore.dart';

import '../config/constants.dart';

/// Supported user roles stored in Firestore `users/{uid}.role`.
enum UserRole {
  customer(AppRoles.customer, AppRoles.customerLabel),
  dealer(AppRoles.dealer, AppRoles.dealerLabel);

  const UserRole(this.value, this.label);

  /// Exact string persisted in Firestore.
  final String value;

  /// Human-readable label shown in the UI.
  final String label;

  /// Parses a Firestore role string, normalizing case/whitespace and defaulting
  /// to [UserRole.customer] when missing or unknown.
  static UserRole fromString(dynamic rawRole) {
    final normalized = rawRole is String ? rawRole.trim().toLowerCase() : null;
    return UserRole.values.firstWhere(
      (role) => role.value == normalized,
      orElse: () => UserRole.customer,
    );
  }
}

/// Application user profile stored in the Firestore `users` collection.
class AppUser {
  const AppUser({
    required this.uid,
    required this.name,
    required this.email,
    required this.role,
    required this.approved,
    this.createdAt,
  });

  final String uid;
  final String name;
  final String email;
  final UserRole role;
  final bool approved;
  final DateTime? createdAt;

  /// Whether this user is allowed to see dealer wholesale pricing.
  bool get canViewWholesalePricing => role == UserRole.dealer && approved;

  /// Creates an [AppUser] safely from a Firestore document snapshot.
  factory AppUser.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? <String, dynamic>{};
    final timestamp = data['createdAt'];
    final rawName = data['name'];
    final rawEmail = data['email'];
    final rawApproved = data['approved'];

    return AppUser(
      uid: doc.id,
      name: rawName is String ? rawName.trim() : '',
      email: rawEmail is String ? rawEmail.trim() : '',
      role: UserRole.fromString(data['role']),
      approved: rawApproved is bool ? rawApproved : false,
      createdAt: timestamp is Timestamp ? timestamp.toDate() : null,
    );
  }
}
