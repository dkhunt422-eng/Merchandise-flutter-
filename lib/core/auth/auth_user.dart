class AuthUser {
  const AuthUser({
    required this.id,
    required this.name,
    required this.email,
    required this.roles,
    required this.permissions,
  });

  final int id;
  final String name;
  final String email;
  final List<String> roles;
  final Set<String> permissions;

  factory AuthUser.fromJson(Map<String, dynamic> json) => AuthUser(
    id: json['id'] as int,
    name: json['name'] as String? ?? '',
    email: json['email'] as String? ?? '',
    roles: (json['roles'] as List<dynamic>? ?? const [])
        .map((role) => role['slug'] as String)
        .toList(growable: false),
    permissions: (json['permissions'] as List<dynamic>? ?? const [])
        .cast<String>()
        .toSet(),
  );

  bool can(String permission) => permissions.contains(permission);
}
