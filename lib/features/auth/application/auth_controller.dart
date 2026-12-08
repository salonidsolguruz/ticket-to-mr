import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/auth_exceptions.dart';
import '../domain/auth_repository.dart';
import '../domain/user.dart';
import 'app_lock_controller.dart';
import 'providers.dart';

enum AuthStatus { restoring, unauthenticated, authenticated }

class AuthState {
  const AuthState._(this.status, this.session, this.offerBiometric);

  const AuthState.restoring() : this._(AuthStatus.restoring, null, false);
  const AuthState.unauthenticated()
    : this._(AuthStatus.unauthenticated, null, false);
  const AuthState.authenticated(
    AuthSession session, {
    bool offerBiometric = false,
  }) : this._(AuthStatus.authenticated, session, offerBiometric);

  final AuthStatus status;
  final AuthSession? session;

  /// Home should offer Face ID / fingerprint once.
  final bool offerBiometric;

  AuthUser? get user => session?.user;
  bool get isAuthenticated => status == AuthStatus.authenticated;
}

const sessionKey = 'session';

final authControllerProvider = NotifierProvider<AuthController, AuthState>(
  AuthController.new,
);

class AuthController extends Notifier<AuthState> {
  @override
  AuthState build() {
    Future.microtask(restore);
    return const AuthState.restoring();
  }

  AuthRepository get _repo => ref.read(authRepositoryProvider);
  AppLockController get _lock => ref.read(appLockControllerProvider.notifier);

  String get _token => state.session!.token;

  /// App start: no saved login goes to Sign In; otherwise the server checks it.
  /// An unreachable server still opens the app with the saved profile.
  Future<void> restore() async {
    final store = ref.read(localStoreProvider);
    final raw = await store.read(sessionKey);
    if (raw == null) {
      state = const AuthState.unauthenticated();
      return;
    }
    AuthSession session;
    try {
      session = AuthSession.fromJson(
        (jsonDecode(raw) as Map).cast<String, Object?>(),
      );
    } catch (_) {
      await store.clear();
      state = const AuthState.unauthenticated();
      return;
    }
    try {
      final user = await _repo.validateSession(session);
      session = session.copyWith(user: user);
      await store.write(sessionKey, jsonEncode(session.toJson()));
    } on SessionRejectedFailure {
      await store.clear();
      state = const AuthState.unauthenticated();
      return;
    } on Object {
      // Unreachable (or anything unexpected): keep the saved profile.
    }
    await _lock.loadAtStart();
    state = AuthState.authenticated(session);
  }

  Future<void> signIn(String email, String password) async =>
      _startSession(await _repo.signIn(email.trim(), password));

  Future<void> signInWithSocial(
    SocialProvider provider,
    SocialAccount account,
  ) async => _startSession(await _repo.signInWithSocial(provider, account));

  Future<void> _startSession(AuthSession session) async {
    final store = ref.read(localStoreProvider);
    await store.write(sessionKey, jsonEncode(session.toJson()));
    final offer = await _lock.shouldOffer();
    state = AuthState.authenticated(session, offerBiometric: offer);
  }

  /// Home calls this once the offer dialog was answered or dismissed.
  void biometricOfferHandled() {
    final s = state.session;
    if (s != null) state = AuthState.authenticated(s);
  }

  /// Returns the email-link token so the demo UI can open it.
  Future<String> register(String email, String password) =>
      _repo.register(email.trim(), password);

  Future<void> verifyEmail(String token) => _repo.verifyEmail(token);

  Future<void> requestPasswordReset(String email) =>
      _repo.requestPasswordReset(email.trim());

  Future<void> resetPassword(String email, String code, String password) =>
      _repo.resetPassword(email.trim(), code.trim(), password);

  Future<void> changePassword({
    String? currentPassword,
    required String newPassword,
  }) async {
    await _repo.changePassword(
      _token,
      currentPassword: currentPassword,
      newPassword: newPassword,
    );
    await _updateUser(state.user!.copyWith(hasPassword: true));
  }

  Future<void> updateProfile({String? displayName, int? avatarIndex}) async {
    final user = await _repo.updateProfile(
      _token,
      displayName: displayName,
      avatarIndex: avatarIndex,
    );
    await _updateUser(user);
  }

  Future<void> _updateUser(AuthUser user) async {
    final session = state.session!.copyWith(user: user);
    await ref
        .read(localStoreProvider)
        .write(sessionKey, jsonEncode(session.toJson()));
    state = AuthState.authenticated(session);
  }

  Future<List<DeviceSession>> devices() => _repo.devices(_token);

  /// Signing out the current device is the same as logging out.
  Future<void> signOutDevice(DeviceSession device) async {
    if (device.isCurrent) return logout();
    await _repo.signOutDevice(_token, device.id);
  }

  Future<void> requestAccountDeletion() => _repo.requestAccountDeletion(_token);

  Future<void> deleteAccount(String code) async {
    await _repo.deleteAccount(_token, code.trim());
    await _clearLocal();
  }

  /// Clears the saved login and local data, then Sign In shows.
  Future<void> logout() async {
    final token = state.session?.token;
    if (token != null) {
      try {
        await _repo.signOut(token);
      } on Object {
        // The server may be unreachable; local data is cleared regardless.
      }
    }
    await _clearLocal();
  }

  Future<void> _clearLocal() async {
    await ref.read(localStoreProvider).clear();
    ref.read(appLockControllerProvider.notifier).reset();
    state = const AuthState.unauthenticated();
  }
}
