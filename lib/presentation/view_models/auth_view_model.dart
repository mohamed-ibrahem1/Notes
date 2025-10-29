import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../../data/repositories/auth_repository.dart';

/// ViewModel for managing authentication presentation logic and UI state.
///
/// Follows MVVM pattern - contains UI state and presentation logic only.
/// All business logic is delegated to AuthRepository.
class AuthViewModel extends ChangeNotifier {
  final AuthRepository _repository;

  // UI State
  User? _user;
  bool _isLoading = true;

  // Auth state subscription
  StreamSubscription<User?>? _authStateSubscription;

  AuthViewModel({required AuthRepository repository})
    : _repository = repository {
    _initialize();
  }

  // Getters - UI State
  User? get user => _user;
  bool get isLoading => _isLoading;
  bool get isSignedIn => _user != null;

  /// Initialize the view model
  void _initialize() {
    // Listen to auth state changes
    _authStateSubscription = _repository.authStateChanges().listen((u) {
      _user = u;
      _isLoading = false;
      notifyListeners();
    });
  }

  @override
  void dispose() {
    _authStateSubscription?.cancel();
    super.dispose();
  }

  /// Command: Sign in with email and password
  Future<void> signIn(String email, String password) async {
    _setLoading(true);

    try {
      await _repository.signIn(email: email, password: password);
    } catch (e) {
      if (kDebugMode) print('Error signing in: $e');
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  /// Command: Sign up with email and password
  Future<void> signUp(String email, String password) async {
    _setLoading(true);

    try {
      await _repository.signUp(email: email, password: password);
    } catch (e) {
      if (kDebugMode) print('Error signing up: $e');
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  /// Command: Sign out
  Future<void> signOut() async {
    try {
      await _repository.signOut();
    } catch (e) {
      if (kDebugMode) print('Error signing out: $e');
      rethrow;
    }
  }

  /// Command: Send password reset email
  Future<void> sendPasswordResetEmail(String email) async {
    _setLoading(true);

    try {
      await _repository.sendPasswordResetEmail(email: email);
    } catch (e) {
      if (kDebugMode) print('Error sending password reset email: $e');
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  /// Command: Delete user account
  Future<void> deleteAccount() async {
    _setLoading(true);

    try {
      await _repository.deleteAccount();
    } catch (e) {
      if (kDebugMode) print('Error deleting account: $e');
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  // Private helper methods
  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }
}
