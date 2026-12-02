import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../models/app_user.dart';
import '../services/auth_service.dart';

/// Exposes Firebase authentication state and Firestore user profile (`role`, `approved`)
/// to the widget tree via `provider`.
class AuthProvider extends ChangeNotifier {
  AuthProvider({AuthService? authService})
      : _authService = authService ?? AuthService() {
    _user = _authService.currentUser;
    _authSubscription = _authService.authStateChanges.listen(_onAuthStateChanged);

    if (_user != null) {
      _loadUserProfile(_user!.uid);
    }
  }

  final AuthService _authService;
  StreamSubscription<User?>? _authSubscription;

  User? _user;
  AppUser? _appUser;
  bool _isLoadingProfile = false;
  bool _isSubmitting = false;
  bool _isRegistering = false;
  String? _errorMessage;

  /// Currently signed-in Firebase user, or `null` when logged out.
  User? get user => _user;

  /// Firestore profile for the signed-in user.
  AppUser? get appUser => _appUser;

  /// Convenience getters for role-based routing.
  UserRole? get role => appUser?.role;
  bool get approved => appUser?.approved ?? false;

  /// Whether the provider is currently fetching the Firestore profile.
  bool get isLoadingProfile => _isLoadingProfile;

  /// Whether a login or registration request is in flight.
  bool get isSubmitting => _isSubmitting;

  /// Latest user-facing error message, if any.
  String? get errorMessage => _errorMessage;

  void clearError() {
    if (_errorMessage != null) {
      _errorMessage = null;
      notifyListeners();
    }
  }

  Future<void> _onAuthStateChanged(User? firebaseUser) async {
    _user = firebaseUser;

    if (firebaseUser == null) {
      _appUser = null;
      _isLoadingProfile = false;
      notifyListeners();
      return;
    }

    // Registration writes the Firestore profile immediately after Auth account
    // creation; skip premature reads while register() is finishing that write.
    if (_isRegistering) {
      return;
    }

    await _loadUserProfile(firebaseUser.uid);
  }

  Future<void> _loadUserProfile(String uid) async {
    _isLoadingProfile = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _appUser = await _authService.getUserData(uid);
      if (_appUser == null) {
        _errorMessage = 'User profile not found. Please contact support.';
      }
    } on AuthServiceException catch (e) {
      _appUser = null;
      _errorMessage = e.message;
    } finally {
      _isLoadingProfile = false;
      notifyListeners();
    }
  }

  /// Re-fetches the signed-in user's Firestore profile (useful on pending approval).
  Future<void> refreshUserData() async {
    final current = _user;
    if (current == null) return;
    await _loadUserProfile(current.uid);
  }

  /// Signs in with email and password. Returns `true` on success.
  Future<bool> login({
    required String email,
    required String password,
  }) async {
    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _authService.login(email: email, password: password);
      return true;
    } on AuthServiceException catch (e) {
      _errorMessage = e.message;
      return false;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  /// Creates a new user account and Firestore profile. Returns `true` on success.
  Future<bool> register({
    required String name,
    required String email,
    required String password,
    required UserRole role,
  }) async {
    _isSubmitting = true;
    _isRegistering = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final createdProfile = await _authService.register(
        name: name,
        email: email,
        password: password,
        role: role,
      );
      _user = _authService.currentUser;
      _appUser = createdProfile;
      return true;
    } on AuthServiceException catch (e) {
      _errorMessage = e.message;
      return false;
    } finally {
      _isRegistering = false;
      _isSubmitting = false;
      notifyListeners();
    }
  }

  /// Signs out the current user and clears cached profile state.
  Future<void> logout() async {
    _errorMessage = null;
    await _authService.logout();
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    super.dispose();
  }
}

