import '../domain/auth_exceptions.dart';
import '../domain/auth_repository.dart';
import '../domain/user.dart';

/// In-memory server. Everything is forgotten when the process exits, except
/// that a saved login with an unknown token is accepted again (see
/// [validateSession]), so restarting the demo app keeps you signed in.
class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({this.delay = const Duration(milliseconds: 500)}) {
    _users['demo@example.com'] = _Account(
      user: const AuthUser(
        id: 'u-demo',
        email: 'demo@example.com',
        displayName: 'Demo User',
      ),
      password: 'password123',
      verified: true,
    );
  }

  /// Code accepted for password reset and account deletion.
  static const demoCode = '123456';

  final Duration delay;
  final Map<String, _Account> _users = {};
  final Map<String, String> _tokenToEmail = {};

  /// Tokens the server rejects for good (signed out, deleted, forced).
  final Set<String> _revoked = {};
  final Map<String, List<_Device>> _devices = {};
  int _nextId = 1;

  /// Test hooks.
  bool unreachable = false;
  void forceSessionRejected() {
    _revoked.addAll(_tokenToEmail.keys);
    _tokenToEmail.clear();
  }

  Future<void> _wait() async {
    if (delay > Duration.zero) await Future<void>.delayed(delay);
    if (unreachable) throw const UnreachableFailure();
  }

  static String _key(String email) => email.trim().toLowerCase();

  _Account _accountFor(String token) {
    final email = _tokenToEmail[token];
    final account = email == null ? null : _users[email];
    if (account == null) throw const SessionRejectedFailure();
    return account;
  }

  AuthSession _startSession(_Account account) {
    final token = 'fake-token-${_nextId++}';
    final email = _key(account.user.email);
    _tokenToEmail[token] = email;
    final list = _devices.putIfAbsent(email, () => []);
    if (list.isEmpty && email == 'demo@example.com') {
      list.addAll([
        _Device(
          'd-pixel',
          'Pixel 8 (Android)',
          null,
          DateTime.now().subtract(const Duration(hours: 3)),
        ),
        _Device(
          'd-ipad',
          'iPad (iOS)',
          null,
          DateTime.now().subtract(const Duration(days: 2)),
        ),
      ]);
    }
    list.add(_Device('d-${_nextId++}', 'This device', token, DateTime.now()));
    return AuthSession(user: account.user, token: token);
  }

  @override
  Future<AuthSession> signIn(String email, String password) async {
    await _wait();
    final account = _users[_key(email)];
    if (account == null || account.password != password) {
      throw const AuthFailure('Incorrect email or password.');
    }
    if (!account.verified) {
      throw const AuthFailure('Please verify your email first.');
    }
    return _startSession(account);
  }

  @override
  Future<String> register(String email, String password) async {
    await _wait();
    final key = _key(email);
    if (_users.containsKey(key)) {
      throw const AuthFailure('That email is already registered.');
    }
    _users[key] = _Account(
      user: AuthUser(id: 'u-${_nextId++}', email: email.trim()),
      password: password,
      verified: false,
    );
    return 'verify-$key';
  }

  @override
  Future<void> verifyEmail(String token) async {
    await _wait();
    final key = token.startsWith('verify-') ? token.substring(7) : '';
    final account = _users[key];
    if (account == null) {
      throw const AuthFailure('This link is invalid or has expired.');
    }
    account.verified = true;
  }

  @override
  Future<AuthSession> signInWithSocial(
    SocialProvider provider,
    SocialAccount account,
  ) async {
    await _wait();
    final key = _key(account.email);
    final existing =
        _users[key] ??
        (_users[key] = _Account(
          user: AuthUser(
            id: 'u-${_nextId++}',
            email: account.email.trim(),
            displayName: account.name,
            hasPassword: false,
          ),
          password: null,
          verified: true,
        ));
    existing.verified = true;
    return _startSession(existing);
  }

  @override
  Future<void> requestPasswordReset(String email) => _wait();

  @override
  Future<void> resetPassword(
    String email,
    String code,
    String newPassword,
  ) async {
    await _wait();
    final account = _users[_key(email)];
    if (account == null || code != demoCode) {
      throw const AuthFailure('That code is invalid or has expired.');
    }
    account.password = newPassword;
    account.user = account.user.copyWith(hasPassword: true);
  }

  /// A token this server has never seen (it was restarted) is accepted again
  /// and the saved profile is trusted, as a stand-in for a persistent server.
  @override
  Future<AuthUser> validateSession(AuthSession session) async {
    await _wait();
    if (_revoked.contains(session.token)) throw const SessionRejectedFailure();
    if (!_tokenToEmail.containsKey(session.token)) {
      final key = _key(session.user.email);
      final known = _users[key];
      if (known == null) {
        _users[key] = _Account(
          user: session.user,
          password: session.user.hasPassword ? 'unknown-after-restart' : null,
          verified: true,
        );
      }
      _tokenToEmail[session.token] = key;
      _devices
          .putIfAbsent(key, () => [])
          .add(
            _Device(
              'd-${_nextId++}',
              'This device',
              session.token,
              DateTime.now(),
            ),
          );
    }
    return _accountFor(session.token).user;
  }

  @override
  Future<void> changePassword(
    String token, {
    String? currentPassword,
    required String newPassword,
  }) async {
    await _wait();
    final account = _accountFor(token);
    if (account.user.hasPassword && account.password != currentPassword) {
      throw const AuthFailure('Your current password is incorrect.');
    }
    account.password = newPassword;
    account.user = account.user.copyWith(hasPassword: true);
  }

  @override
  Future<AuthUser> updateProfile(
    String token, {
    String? displayName,
    int? avatarIndex,
  }) async {
    await _wait();
    final account = _accountFor(token);
    account.user = account.user.copyWith(
      displayName: displayName,
      avatarIndex: avatarIndex,
    );
    return account.user;
  }

  @override
  Future<List<DeviceSession>> devices(String token) async {
    await _wait();
    final account = _accountFor(token);
    final list = _devices[_key(account.user.email)] ?? const <_Device>[];
    return [
      for (final d in list)
        DeviceSession(
          id: d.id,
          name: d.name,
          lastActive: d.lastActive,
          isCurrent: d.token == token,
        ),
    ];
  }

  @override
  Future<void> signOutDevice(String token, String deviceId) async {
    await _wait();
    final account = _accountFor(token);
    final list = _devices[_key(account.user.email)] ?? [];
    final device = list.where((d) => d.id == deviceId).firstOrNull;
    if (device == null) return;
    list.remove(device);
    if (device.token != null) {
      _tokenToEmail.remove(device.token);
      _revoked.add(device.token!);
    }
  }

  @override
  Future<void> requestAccountDeletion(String token) async {
    await _wait();
    _accountFor(token);
  }

  @override
  Future<void> deleteAccount(String token, String code) async {
    await _wait();
    final account = _accountFor(token);
    if (code != demoCode) {
      throw const AuthFailure('That code is invalid or has expired.');
    }
    final key = _key(account.user.email);
    _users.remove(key);
    _devices.remove(key);
    _revoked.addAll(
      _tokenToEmail.entries.where((e) => e.value == key).map((e) => e.key),
    );
    _tokenToEmail.removeWhere((_, email) => email == key);
  }

  @override
  Future<void> signOut(String token) async {
    await _wait();
    final email = _tokenToEmail.remove(token);
    _revoked.add(token);
    if (email != null) {
      _devices[email]?.removeWhere((d) => d.token == token);
    }
  }
}

class _Account {
  _Account({
    required this.user,
    required this.password,
    required this.verified,
  });

  AuthUser user;
  String? password;
  bool verified;
}

class _Device {
  _Device(this.id, this.name, this.token, this.lastActive);

  final String id;
  final String name;
  final String? token;
  final DateTime lastActive;
}
