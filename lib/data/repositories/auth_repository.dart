import 'package:firebase_auth/firebase_auth.dart';

import '../data_sources/remote/auth_remote_data_source.dart';

/// Repository that manages authentication.
///
/// This is the single source of truth for authentication state.
/// Follows the repository pattern for clean architecture.
class AuthRepository {
  final AuthRemoteDataSource _remoteDataSource;

  AuthRepository({required AuthRemoteDataSource remoteDataSource})
    : _remoteDataSource = remoteDataSource;

  /// Get current user
  User? getCurrentUser() => _remoteDataSource.getCurrentUser();

  /// Stream of auth state changes
  Stream<User?> authStateChanges() => _remoteDataSource.authStateChanges();

  /// Sign in with email and password
  Future<UserCredential> signIn({
    required String email,
    required String password,
  }) async {
    return await _remoteDataSource.signInWithEmailAndPassword(
      email: email,
      password: password,
    );
  }

  /// Create new user account
  Future<UserCredential> signUp({
    required String email,
    required String password,
  }) async {
    return await _remoteDataSource.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
  }

  /// Sign out current user
  Future<void> signOut() async {
    await _remoteDataSource.signOut();
  }

  /// Send password reset email
  Future<void> sendPasswordResetEmail({required String email}) async {
    await _remoteDataSource.sendPasswordResetEmail(email: email);
  }

  /// Delete current user account
  Future<void> deleteAccount() async {
    await _remoteDataSource.deleteUser();
  }

  /// Check if user is signed in
  bool get isSignedIn => _remoteDataSource.getCurrentUser() != null;
}
