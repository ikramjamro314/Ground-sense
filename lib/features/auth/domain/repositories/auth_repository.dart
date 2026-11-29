import '../models/app_user.dart';

abstract class AuthRepository {
  Future<AppUser> loginAsOperator({
    required String email,
    required String password,
  });

  Future<AppUser> enterAsViewer();

  Future<void> logout();

  AppUser? get currentUser;

  Stream<AppUser?> authStateChanges();
}
