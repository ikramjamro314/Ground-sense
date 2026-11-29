import 'package:firebase_auth/firebase_auth.dart';
import '../../domain/models/app_user.dart';

class FirebaseAuthDataSource {
  final FirebaseAuth? _firebaseAuth;

  FirebaseAuthDataSource(this._firebaseAuth);

  bool get isAvailable => _firebaseAuth != null;

  Stream<AppUser?> authStateChanges() {
    if (_firebaseAuth == null) {
      return Stream.value(null);
    }
    return _firebaseAuth.authStateChanges().map((user) {
      if (user == null) return null;
      return AppUser(
        id: user.uid,
        email: user.email ?? 'operator@groundsense.app',
        role: UserRole.operator,
        displayName: user.displayName ?? 'Project Field Operator',
      );
    });
  }

  Future<AppUser> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    final trimmedEmail = email.trim();
    final trimmedPassword = password.trim();

    if (_firebaseAuth != null) {
      try {
        final credential = await _firebaseAuth.signInWithEmailAndPassword(
          email: trimmedEmail,
          password: trimmedPassword,
        );
        final user = credential.user;
        if (user == null) {
          throw const FormatException('Failed to retrieve user from Firebase.');
        }

        return AppUser(
          id: user.uid,
          email: user.email ?? trimmedEmail,
          role: UserRole.operator,
          displayName: user.displayName ?? 'Project Field Operator',
        );
      } on FirebaseAuthException catch (e) {
        throw _translateFirebaseError(e);
      }
    } else {
      // Graceful fallback for local development before google-services.json / firebase options are configured
      await Future<void>.delayed(const Duration(milliseconds: 600));

      if (trimmedPassword.length < 6) {
        throw const FormatException('Password must be at least 6 characters.');
      }

      return AppUser(
        id: 'operator-mock-id',
        email: trimmedEmail,
        role: UserRole.operator,
        displayName: 'Project Field Operator',
      );
    }
  }

  Future<void> signOut() async {
    if (_firebaseAuth != null) {
      await _firebaseAuth.signOut();
    }
  }

  String _translateFirebaseError(FirebaseAuthException e) {
    return switch (e.code) {
      'user-not-found' => 'No operator account found with this email.',
      'wrong-password' => 'Incorrect password. Please verify your credentials.',
      'invalid-credential' => 'Invalid email or password.',
      'invalid-email' => 'The email address format is not valid.',
      'user-disabled' => 'This operator account has been deactivated.',
      'too-many-requests' => 'Too many failed attempts. Please try again later.',
      'network-request-failed' => 'Network error. Please check your internet connection.',
      _ => e.message ?? 'Authentication failed. Code: ${e.code}',
    };
  }
}
