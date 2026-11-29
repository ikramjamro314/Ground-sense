import 'dart:async';
import 'package:uuid/uuid.dart';

import '../../domain/models/app_user.dart';
import '../../domain/repositories/auth_repository.dart';
import '../sources/firebase_auth_data_source.dart';

class AuthRepositoryImpl implements AuthRepository {
  final FirebaseAuthDataSource _dataSource;
  final _userController = StreamController<AppUser?>.broadcast();
  AppUser? _currentUser;

  AuthRepositoryImpl(this._dataSource) {
    // Listen to remote changes if available
    _dataSource.authStateChanges().listen((user) {
      if (_currentUser?.isViewer ?? false) {
        // Do not override viewer session with remote null
        return;
      }
      _currentUser = user;
      _userController.add(user);
    });
  }

  @override
  AppUser? get currentUser => _currentUser;

  @override
  Stream<AppUser?> authStateChanges() => _userController.stream;

  @override
  Future<AppUser> loginAsOperator({
    required String email,
    required String password,
  }) async {
    final user = await _dataSource.signInWithEmailAndPassword(
      email: email,
      password: password,
    );
    _currentUser = user;
    _userController.add(user);
    return user;
  }

  @override
  Future<AppUser> enterAsViewer() async {
    final viewerUser = AppUser(
      id: const Uuid().v4(),
      email: 'viewer@groundsense.app',
      role: UserRole.viewer,
      displayName: 'Field Viewer',
    );
    _currentUser = viewerUser;
    _userController.add(viewerUser);
    return viewerUser;
  }

  @override
  Future<void> logout() async {
    await _dataSource.signOut();
    _currentUser = null;
    _userController.add(null);
  }
}
