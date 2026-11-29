import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/repositories/auth_repository_impl.dart';
import '../data/sources/firebase_auth_data_source.dart';
import '../domain/models/app_user.dart';
import '../domain/repositories/auth_repository.dart';
import '../viewmodels/auth_viewmodel.dart';

/// Provider for raw FirebaseAuth instance (null if Firebase not initialized)
final firebaseAuthProvider = Provider<FirebaseAuth?>((ref) {
  try {
    if (Firebase.apps.isNotEmpty) {
      return FirebaseAuth.instance;
    }
  } catch (_) {}
  return null;
});

/// Data source provider injecting FirebaseAuth
final authDataSourceProvider = Provider<FirebaseAuthDataSource>((ref) {
  final firebaseAuth = ref.watch(firebaseAuthProvider);
  return FirebaseAuthDataSource(firebaseAuth);
});

/// Repository provider for dependency injection across viewmodels and features
final authRepositoryProvider = Provider<AuthRepository>((ref) {
  final dataSource = ref.watch(authDataSourceProvider);
  return AuthRepositoryImpl(dataSource);
});

/// Current user state provider
final currentUserProvider = Provider<AppUser?>((ref) {
  return ref.watch(authViewModelProvider).user;
});

/// Active user role provider
final userRoleProvider = Provider<UserRole?>((ref) {
  return ref.watch(currentUserProvider)?.role;
});

/// Convenience boolean for Operator role
final isOperatorProvider = Provider<bool>((ref) {
  return ref.watch(userRoleProvider) == UserRole.operator;
});

/// Convenience boolean for Viewer role
final isViewerProvider = Provider<bool>((ref) {
  return ref.watch(userRoleProvider) == UserRole.viewer;
});
