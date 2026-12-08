import 'package:flutter_test/flutter_test.dart';
import 'package:ticket_to_mr/core/router/app_router.dart';
import 'package:ticket_to_mr/features/auth/application/app_lock_controller.dart';
import 'package:ticket_to_mr/features/auth/application/auth_controller.dart';
import 'package:ticket_to_mr/features/auth/domain/user.dart';

void main() {
  const out = AuthState.unauthenticated();
  final inState = AuthState.authenticated(
    const AuthSession(
      user: AuthUser(id: '1', email: 'a@b.co'),
      token: 't',
    ),
  );
  const open = AppLockState();
  const locked = AppLockState(enabled: true, locked: true);

  String? go(AuthState a, AppLockState l, String path) =>
      redirectFor(auth: a, lock: l, path: path);

  test('restoring shows the splash', () {
    expect(go(const AuthState.restoring(), open, Routes.home), Routes.splash);
    expect(go(const AuthState.restoring(), open, Routes.splash), isNull);
  });

  test('logged out: private screens go to Sign In, public ones stay', () {
    expect(go(out, open, Routes.home), Routes.signIn);
    expect(go(out, open, Routes.devices), Routes.signIn);
    expect(go(out, open, Routes.splash), Routes.signIn);
    for (final p in [
      Routes.signIn,
      Routes.register,
      Routes.checkEmail,
      Routes.verifyEmail,
      Routes.forgotPassword,
      Routes.resetPassword,
    ]) {
      expect(go(out, open, p), isNull, reason: p);
    }
  });

  test('logged in: auth screens go Home, private ones stay', () {
    expect(go(inState, open, Routes.signIn), Routes.home);
    expect(go(inState, open, Routes.splash), Routes.home);
    expect(go(inState, open, Routes.profile), isNull);
    expect(go(inState, open, Routes.verifyEmail), isNull);
  });

  test('locked: the lock screen comes first', () {
    expect(go(inState, locked, Routes.home), Routes.lock);
    expect(go(inState, locked, Routes.profile), Routes.lock);
    expect(go(inState, locked, Routes.lock), isNull);
    expect(go(inState, open, Routes.lock), Routes.home);
  });
}
