class AccessPermission {
  const AccessPermission({
    required this.id,
    required this.name,
    required this.slug,
    required this.module,
  });

  final int id;
  final String name;
  final String slug;
  final String module;

  factory AccessPermission.fromJson(Map<String, dynamic> json) =>
      AccessPermission(
        id: json['id'] as int,
        name: json['name'] as String? ?? '',
        slug: json['slug'] as String? ?? '',
        module: json['module'] as String? ?? '',
      );
}

class AccessRole {
  const AccessRole({
    required this.id,
    required this.name,
    required this.slug,
    required this.description,
    required this.usersCount,
    required this.permissions,
  });

  final int id;
  final String name;
  final String slug;
  final String? description;
  final int usersCount;
  final List<AccessPermission> permissions;

  factory AccessRole.fromJson(Map<String, dynamic> json) => AccessRole(
    id: json['id'] as int,
    name: json['name'] as String? ?? '',
    slug: json['slug'] as String? ?? '',
    description: json['description'] as String?,
    usersCount: json['users_count'] as int? ?? 0,
    permissions: (json['permissions'] as List<dynamic>? ?? const [])
        .map((row) => AccessPermission.fromJson(row as Map<String, dynamic>))
        .toList(growable: false),
  );
}

class ManagedUser {
  const ManagedUser({
    required this.id,
    required this.name,
    required this.email,
    required this.phone,
    required this.isActive,
    required this.roles,
    required this.permissions,
    this.employeeId,
    this.employeeCode,
    this.employeeName,
  });

  final int id;
  final String name;
  final String email;
  final String? phone;
  final bool isActive;
  final List<ManagedUserRole> roles;
  final List<String> permissions;
  final int? employeeId;
  final String? employeeCode;
  final String? employeeName;

  factory ManagedUser.fromJson(Map<String, dynamic> json) {
    final employee = json['employee'] as Map<String, dynamic>?;
    return ManagedUser(
      id: json['id'] as int,
      name: json['name'] as String? ?? '',
      email: json['email'] as String? ?? '',
      phone: json['phone'] as String?,
      isActive: json['is_active'] as bool? ?? false,
      roles: (json['roles'] as List<dynamic>? ?? const [])
          .map((row) => ManagedUserRole.fromJson(row as Map<String, dynamic>))
          .toList(growable: false),
      permissions: (json['permissions'] as List<dynamic>? ?? const [])
          .cast<String>(),
      employeeId: employee?['id'] as int?,
      employeeCode: employee?['employee_code'] as String?,
      employeeName: employee?['name'] as String?,
    );
  }
}

class ManagedUserRole {
  const ManagedUserRole({
    required this.id,
    required this.name,
    required this.slug,
  });

  final int id;
  final String name;
  final String slug;

  factory ManagedUserRole.fromJson(Map<String, dynamic> json) =>
      ManagedUserRole(
        id: json['id'] as int,
        name: json['name'] as String? ?? '',
        slug: json['slug'] as String? ?? '',
      );
}

class AccessUserPage {
  const AccessUserPage({
    required this.users,
    required this.currentPage,
    required this.lastPage,
  });

  final List<ManagedUser> users;
  final int currentPage;
  final int lastPage;
}
