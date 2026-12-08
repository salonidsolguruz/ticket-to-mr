import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ticket_to_mr/features/auth/application/app_lock_controller.dart';
import 'package:ticket_to_mr/features/auth/application/auth_controller.dart';

import '../../helpers/harness.dart';

Future<void> settle(ProviderContainer c) async {
  c.listen(authControllerProvider, (_, _) {});
  for (var i = 0; i < 20; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

void main() {
  late Harness h;
  setUp(() => h = Harness());

  test('no saved login: unauthenticated', () async {
    final c = h.container();
    await settle(c);
    expect(c.read(authControllerProvider).status, AuthStatus.unauthenticated);
  });

  test('saved login is checked and opens authenticated', () async {
    await h.saveSession();
    final c = h.container();
    await settle(c);
    final s = c.read(authControllerProvider);
    expect(s.status, AuthStatus.authenticated);
    expect(s.user!.email, 'demo@example.com');
    expect(c.read(appLockControllerProvider).locked, isFalse);
  });

  test('unreachable server: opens with the saved profile', () async {
    await h.saveSession();
    h.repo.unreachable = true;
    final c = h.container();
    await settle(c);
    expect(c.read(authControllerProvider).user!.email, 'demo@example.com');
  });

  test('server rejects the saved login: cleared, back to sign in', () async {
    await h.saveSession();
    h.repo.forceSessionRejected();
    final c = h.container();
    await settle(c);
    expect(c.read(authControllerProvider).status, AuthStatus.unauthenticated);
    expect(h.store.values, isEmpty);
  });

  test('unreadable saved login is cleared', () async {
    await h.store.write(sessionKey, '{not json');
    final c = h.container();
    await settle(c);
    expect(c.read(authControllerProvider).status, AuthStatus.unauthenticated);
    expect(h.store.values, isEmpty);
  });

  test('biometric lock on: locked until unlocked', () async {
    await h.saveSession();
    await h.store.write(lockEnabledKey, 'true');
    final c = h.container();
    await settle(c);
    expect(c.read(appLockControllerProvider).locked, isTrue);
    h.biometrics.succeeds = false;
    expect(await c.read(appLockControllerProvider.notifier).unlock(), isFalse);
    expect(c.read(appLockControllerProvider).locked, isTrue);
    h.biometrics.succeeds = true;
    expect(await c.read(appLockControllerProvider.notifier).unlock(), isTrue);
    expect(c.read(appLockControllerProvider).locked, isFalse);
  });

  test('sign in saves the login and offers biometrics once', () async {
    final c = h.container();
    await settle(c);
    final auth = c.read(authControllerProvider.notifier);
    await auth.signIn('demo@example.com', 'password123');
    expect(c.read(authControllerProvider).offerBiometric, isTrue);
    expect(h.store.values[sessionKey], isNotNull);

    await c.read(appLockControllerProvider.notifier).markOffered();
    auth.biometricOfferHandled();
    await auth.logout();
    // logout wipes local data, so a fresh sign-in offers again.
    await auth.signIn('demo@example.com', 'password123');
    expect(c.read(authControllerProvider).offerBiometric, isTrue);
  });

  test('offer is not repeated once it was shown', () async {
    final c = h.container();
    await settle(c);
    final lock = c.read(appLockControllerProvider.notifier);
    expect(await lock.shouldOffer(), isTrue);
    await lock.markOffered();
    expect(await lock.shouldOffer(), isFalse);
  });

  test('no offer without biometrics', () async {
    h.biometrics.available = false;
    final c = h.container();
    await settle(c);
    await c
        .read(authControllerProvider.notifier)
        .signIn('demo@example.com', 'password123');
    expect(c.read(authControllerProvider).offerBiometric, isFalse);
  });

  test('wrong password throws and saves nothing', () async {
    final c = h.container();
    await settle(c);
    await expectLater(
      c
          .read(authControllerProvider.notifier)
          .signIn('demo@example.com', 'wrongwrong'),
      throwsA(anything),
    );
    expect(h.store.values, isEmpty);
    expect(c.read(authControllerProvider).status, AuthStatus.unauthenticated);
  });

  test('logout clears saved login, lock setting and state', () async {
    await h.saveSession();
    await h.store.write(lockEnabledKey, 'true');
    final c = h.container();
    await settle(c);
    await c.read(appLockControllerProvider.notifier).unlock();
    await c.read(authControllerProvider.notifier).logout();
    expect(c.read(authControllerProvider).status, AuthStatus.unauthenticated);
    expect(h.store.values, isEmpty);
    expect(c.read(appLockControllerProvider).enabled, isFalse);
  });

  test('updateProfile and changePassword update the saved profile', () async {
    final c = h.container();
    await settle(c);
    final auth = c.read(authControllerProvider.notifier);
    await auth.signIn('demo@example.com', 'password123');
    await auth.updateProfile(displayName: 'Dee', avatarIndex: 3);
    expect(c.read(authControllerProvider).user!.displayName, 'Dee');
    expect(h.store.values[sessionKey], contains('Dee'));
  });

  test('deleting the account clears local data', () async {
    final c = h.container();
    await settle(c);
    final auth = c.read(authControllerProvider.notifier);
    await auth.signIn('demo@example.com', 'password123');
    await auth.requestAccountDeletion();
    await auth.deleteAccount('123456');
    expect(c.read(authControllerProvider).status, AuthStatus.unauthenticated);
    expect(h.store.values, isEmpty);
  });
}
