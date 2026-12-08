/// A signed-in person as the app sees them.
class AuthUser {
  const AuthUser({
    required this.id,
    required this.email,
    this.displayName = '',
    this.avatarIndex = 0,
    this.hasPassword = true,
  });

  final String id;
  final String email;
  final String displayName;

  /// Index into the preset avatars (stand-in for an uploaded photo).
  final int avatarIndex;

  /// False for accounts created through Google, Apple or Facebook that never
  /// set a password.
  final bool hasPassword;

  AuthUser copyWith({
    String? displayName,
    int? avatarIndex,
    bool? hasPassword,
  }) => AuthUser(
    id: id,
    email: email,
    displayName: displayName ?? this.displayName,
    avatarIndex: avatarIndex ?? this.avatarIndex,
    hasPassword: hasPassword ?? this.hasPassword,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'email': email,
    'displayName': displayName,
    'avatarIndex': avatarIndex,
    'hasPassword': hasPassword,
  };

  factory AuthUser.fromJson(Map<String, Object?> json) => AuthUser(
    id: json['id']! as String,
    email: json['email']! as String,
    displayName: (json['displayName'] as String?) ?? '',
    avatarIndex: (json['avatarIndex'] as int?) ?? 0,
    hasPassword: (json['hasPassword'] as bool?) ?? true,
  );
}

/// A user plus the opaque token the server gave this device.
class AuthSession {
  const AuthSession({required this.user, required this.token});

  final AuthUser user;
  final String token;

  AuthSession copyWith({AuthUser? user}) =>
      AuthSession(user: user ?? this.user, token: token);

  Map<String, Object?> toJson() => {'user': user.toJson(), 'token': token};

  factory AuthSession.fromJson(Map<String, Object?> json) => AuthSession(
    user: AuthUser.fromJson((json['user']! as Map).cast<String, Object?>()),
    token: json['token']! as String,
  );
}

/// One logged-in device, as listed on the Active devices screen.
class DeviceSession {
  const DeviceSession({
    required this.id,
    required this.name,
    required this.lastActive,
    required this.isCurrent,
  });

  final String id;
  final String name;
  final DateTime lastActive;
  final bool isCurrent;
}
