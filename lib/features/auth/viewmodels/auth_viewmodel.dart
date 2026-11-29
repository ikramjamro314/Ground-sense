import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/models/app_user.dart';
import '../domain/repositories/auth_repository.dart';
import '../providers/auth_providers.dart';

class AuthState {
  final bool isLoading;
  final AppUser? user;
  final String? errorMessage;

  const AuthState({
    this.isLoading = false,
    this.user,
    this.errorMessage,
  });

  bool get isAuthenticated => user != null;
  bool get isOperator => user?.isOperator ?? false;
  bool get isViewer => user?.isViewer ?? false;
  UserRole? get role => user?.role;

  AuthState copyWith({
    bool? isLoading,
    AppUser? user,
    String? errorMessage,
    bool clearUser = false,
    bool clearError = false,
  }) {
    return AuthState(
      isLoading: isLoading ?? this.isLoading,
      user: clearUser ? null : (user ?? this.user),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class AuthViewModel extends StateNotifier<AuthState> {
  final AuthRepository _repository;

  AuthViewModel(this._repository) : super(const AuthState());

  /// Sets up ephemeral viewer session (Normal User)
  Future<bool> enterAsViewer() async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final user = await _repository.enterAsViewer();
      state = state.copyWith(isLoading: false, user: user);
      return true;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Unable to start viewer session.',
      );
      return false;
    }
  }

  /// Logs in as Operator using Firebase Auth
  Future<bool> loginAsOperator(String email, String password) async {
    final trimmedEmail = email.trim();
    final trimmedPassword = password.trim();

    if (trimmedEmail.isEmpty) {
      state = state.copyWith(errorMessage: 'Please enter your operator email.');
      return false;
    }

    if (trimmedPassword.isEmpty) {
      state = state.copyWith(errorMessage: 'Please enter your password.');
      return false;
    }

    state = state.copyWith(isLoading: true, clearError: true);

    try {
      final user = await _repository.loginAsOperator(
        email: trimmedEmail,
        password: trimmedPassword,
      );
      state = state.copyWith(isLoading: false, user: user);
      return true;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: e is Exception
            ? e.toString().replaceFirst('Exception: ', '')
            : 'Unable to log in. Please check your operator credentials.',
      );
      return false;
    }
  }

  /// Logs out current user session
  Future<void> logout() async {
    state = state.copyWith(isLoading: true);
    await _repository.logout();
    state = const AuthState();
  }

  void clearError() {
    if (state.errorMessage != null) {
      state = state.copyWith(clearError: true);
    }
  }
}

final authViewModelProvider =
    StateNotifierProvider<AuthViewModel, AuthState>((ref) {
      final repo = ref.watch(authRepositoryProvider);
      return AuthViewModel(repo);
    });
