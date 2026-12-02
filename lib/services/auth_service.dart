import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../config/constants.dart';
import '../models/app_user.dart';

/// Handles Firebase Authentication and user profile persistence in Firestore.
class AuthService {
  /// Creates an [AuthService] with optional [FirebaseAuth] and [FirebaseFirestore] overrides.
  AuthService({FirebaseAuth? auth, FirebaseFirestore? firestore})
    : _auth = auth ?? FirebaseAuth.instance,
      _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _usersCollection =>
      _firestore.collection(AppCollections.users);

  /// Emits authentication state changes whenever the user signs in or out.
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  /// Returns the currently authenticated Firebase user, if any.
  User? get currentUser => _auth.currentUser;

  /// Registers a new account and creates the corresponding `users/{uid}` document.
  ///
  /// Customers are approved immediately (`approved: true`), while dealers start
  /// as unapproved (`approved: false`) until verified by an administrator.
  Future<AppUser> register({
    required String name,
    required String email,
    required String password,
    required UserRole role,
  }) async {
    User? createdUser;

    try {
      final cleanName = name.trim();
      final cleanEmail = email.trim();

      final credential = await _auth.createUserWithEmailAndPassword(
        email: cleanEmail,
        password: password,
      );

      final firebaseUser = credential.user;
      if (firebaseUser == null) {
        throw const AuthServiceException(
          'Account creation failed. Please try again.',
        );
      }
      createdUser = firebaseUser;

      await firebaseUser.updateDisplayName(cleanName);

      final isApproved = role == UserRole.customer;

      await _usersCollection.doc(firebaseUser.uid).set({
        'name': cleanName,
        'email': cleanEmail,
        'role': role.value,
        'approved': isApproved,
        'createdAt': FieldValue.serverTimestamp(),
      });

      return AppUser(
        uid: firebaseUser.uid,
        name: cleanName,
        email: cleanEmail,
        role: role,
        approved: isApproved,
        createdAt: DateTime.now(),
      );
    } on FirebaseAuthException catch (e) {
      await _rollbackPartialRegistration(createdUser);
      throw AuthServiceException(_mapAuthError(e));
    } on FirebaseException catch (e) {
      await _rollbackPartialRegistration(createdUser);
      throw AuthServiceException(
        _mapFirestoreError(
          e,
          fallback: 'Could not save user profile. Please try again.',
        ),
      );
    } catch (e) {
      if (e is AuthServiceException) rethrow;
      await _rollbackPartialRegistration(createdUser);
      throw const AuthServiceException(
        'Registration failed. Please try again.',
      );
    }
  }

  Future<void> _rollbackPartialRegistration(User? user) async {
    if (user == null) return;
    try {
      await user.delete();
    } catch (_) {
      try {
        await _auth.signOut();
      } catch (_) {
        // Best-effort cleanup so a half-registered user is not left signed in.
      }
    }
  }

  /// Signs in an existing user with email and password.
  Future<UserCredential> login({
    required String email,
    required String password,
  }) async {
    try {
      return await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
    } on FirebaseAuthException catch (e) {
      throw AuthServiceException(_mapAuthError(e));
    } on FirebaseException catch (e) {
      throw AuthServiceException(
        _mapFirestoreError(e, fallback: 'Sign in failed. Please try again.'),
      );
    } catch (_) {
      throw const AuthServiceException('Sign in failed. Please try again.');
    }
  }

  /// Signs out the current user.
  Future<void> logout() async {
    try {
      await _auth.signOut();
    } on FirebaseException catch (e) {
      throw AuthServiceException(
        _mapFirestoreError(
          e,
          fallback: 'Could not sign out. Please try again.',
        ),
      );
    } catch (_) {
      throw const AuthServiceException('Could not sign out. Please try again.');
    }
  }

  /// Fetches user profile metadata (`name`, `email`, `role`, `approved`) from Firestore.
  Future<AppUser?> getUserData(String uid) async {
    try {
      final doc = await _usersCollection.doc(uid).get();
      if (!doc.exists || doc.data() == null) {
        return null;
      }
      return AppUser.fromFirestore(doc);
    } on FirebaseException catch (e) {
      throw AuthServiceException(
        _mapFirestoreError(
          e,
          fallback: 'Failed to load user profile. Please try again.',
        ),
      );
    } catch (_) {
      throw const AuthServiceException(
        'Failed to load user profile. Please try again.',
      );
    }
  }

  String _mapAuthError(FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-email':
        return 'Please enter a valid email address.';
      case 'user-disabled':
        return 'This account has been disabled.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Invalid email or password.';
      case 'email-already-in-use':
        return 'An account already exists with this email.';
      case 'weak-password':
        return 'Password is too weak. Use at least 6 characters.';
      case 'operation-not-allowed':
        return 'Email/password sign-in is not enabled right now.';
      case 'too-many-requests':
        return 'Too many attempts. Please wait a moment and try again.';
      case 'network-request-failed':
        return 'Network error. Please check your internet connection.';
      case 'requires-recent-login':
        return 'Please sign in again to complete this action.';
      default:
        return 'Authentication failed. Please try again.';
    }
  }

  String _mapFirestoreError(FirebaseException e, {required String fallback}) {
    switch (e.code) {
      case 'permission-denied':
        return 'You do not have permission to perform this action.';
      case 'unavailable':
      case 'deadline-exceeded':
        return 'Service temporarily unavailable. Check your connection and try again.';
      case 'not-found':
        return 'Requested profile data was not found.';
      default:
        return fallback;
    }
  }
}

/// User-friendly exception thrown by [AuthService].
class AuthServiceException implements Exception {
  /// Creates an [AuthServiceException] with a displayable [message].
  const AuthServiceException(this.message);

  final String message;

  @override
  String toString() => message;
}
