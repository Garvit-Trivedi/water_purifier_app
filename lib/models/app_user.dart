import 'package:cloud_firestore/cloud_firestore.dart';

/// Supported user roles stored in Firestore `users/{uid}.role`.
enum UserRole {
  customer('customer', 'Customer'),
  dealer('dealer', 'Dealer');

  const UserRole(this.value, this.label);

  /// Exact string persisted in Firestore.
  final String value;

  /// Human-readable label shown in the UI.
  final String label;

  /// Parses a Firestore role string, defaulting to [UserRole.customer] if unknown.
  static UserRole fromString(String? rawRole) {
    return UserRole.values.firstWhere(
      (role) => role.value == rawRole,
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

  /// Creates an [AppUser] from a Firestore document snapshot.
  factory AppUser.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? <String, dynamic>{};
    final timestamp = data['createdAt'];

    return AppUser(
      uid: doc.id,
      name: (data['name'] as String?)?.trim() ?? '',
      email: (data['email'] as String?)?.trim() ?? '',
      role: UserRole.fromString(data['role'] as String?),
      approved: data['approved'] as bool? ?? false,
      createdAt: timestamp is Timestamp ? timestamp.toDate() : null,
    );
  }
}

