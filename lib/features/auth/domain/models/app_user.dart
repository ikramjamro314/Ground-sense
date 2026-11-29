enum UserRole {
  viewer,
  operator,
}

class AppUser {
  final String id;
  final String email;
  final UserRole role;
  final String? displayName;

  const AppUser({
    required this.id,
    required this.email,
    required this.role,
    this.displayName,
  });

  bool get isOperator => role == UserRole.operator;
  bool get isViewer => role == UserRole.viewer;

  AppUser copyWith({
    String? id,
    String? email,
    UserRole? role,
    String? displayName,
  }) {
    return AppUser(
      id: id ?? this.id,
      email: email ?? this.email,
      role: role ?? this.role,
      displayName: displayName ?? this.displayName,
    );
  }
}
