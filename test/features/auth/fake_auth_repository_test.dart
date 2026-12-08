import 'package:flutter_test/flutter_test.dart';
import 'package:ticket_to_mr/features/auth/data/fake_auth_repository.dart';
import 'package:ticket_to_mr/features/auth/domain/auth_exceptions.dart';
import 'package:ticket_to_mr/features/auth/domain/auth_repository.dart';

void main() {
  late FakeAuthRepository repo;
  setUp(() => repo = FakeAuthRepository(delay: Duration.zero));

  test('signs in the demo user and rejects a wrong password', () async {
    final s = await repo.signIn('Demo@Example.com', 'password123');
    expect(s.user.email, 'demo@example.com');
    expect(
      () => repo.signIn('demo@example.com', 'nope-nope'),
      throwsA(isA<AuthFailure>()),
    );
  });

  test('register needs email verification before sign in', () async {
    final token = await repo.register('new@example.com', 'password1');
    await expectLater(
      repo.signIn('new@example.com', 'password1'),
      throwsA(
        isA<AuthFailure>().having(
          (e) => e.message,
          'message',
          contains('verify'),
        ),
      ),
    );
    await repo.verifyEmail(token);
    expect(
      (await repo.signIn('new@example.com', 'password1')).token,
      isNotEmpty,
    );
  });

  test(
    'register rejects a duplicate email, ignoring case and spaces',
    () async {
      await repo.register('a@example.com', 'password1');
      expect(
        () => repo.register(' A@Example.com ', 'password1'),
        throwsA(isA<AuthFailure>()),
      );
    },
  );

  test('verifyEmail rejects an unknown link', () {
    expect(() => repo.verifyEmail('bogus'), throwsA(isA<AuthFailure>()));
  });

  test(
    'social sign-in creates a password-less account, then reuses it',
    () async {
      const account = SocialAccount(email: 'g@example.com', name: 'G');
      final first = await repo.signInWithSocial(SocialProvider.google, account);
      expect(first.user.hasPassword, isFalse);
      final second = await repo.signInWithSocial(SocialProvider.apple, account);
      expect(second.user.id, first.user.id);
    },
  );

  test('password reset needs the right code', () async {
    await repo.requestPasswordReset('demo@example.com');
    expect(
      () => repo.resetPassword('demo@example.com', '000000', 'newpassword1'),
      throwsA(isA<AuthFailure>()),
    );
    await repo.resetPassword(
      'demo@example.com',
      FakeAuthRepository.demoCode,
      'newpassword1',
    );
    await repo.signIn('demo@example.com', 'newpassword1');
  });

  test('requestPasswordReset does not reveal unknown emails', () async {
    await repo.requestPasswordReset('nobody@example.com');
  });

  test(
    'changePassword checks the current password only if one is set',
    () async {
      final s = await repo.signIn('demo@example.com', 'password123');
      expect(
        () => repo.changePassword(
          s.token,
          currentPassword: 'wrong',
          newPassword: 'abcdefgh',
        ),
        throwsA(isA<AuthFailure>()),
      );
      await repo.changePassword(
        s.token,
        currentPassword: 'password123',
        newPassword: 'abcdefgh',
      );

      final social = await repo.signInWithSocial(
        SocialProvider.google,
        const SocialAccount(email: 'g@example.com', name: 'G'),
      );
      await repo.changePassword(social.token, newPassword: 'firstpass1');
      await repo.signIn('g@example.com', 'firstpass1');
    },
  );

  test(
    'devices list the current one and signing another out removes it',
    () async {
      final s = await repo.signIn('demo@example.com', 'password123');
      var devices = await repo.devices(s.token);
      expect(devices.where((d) => d.isCurrent), hasLength(1));
      final other = devices.firstWhere((d) => !d.isCurrent);
      await repo.signOutDevice(s.token, other.id);
      devices = await repo.devices(s.token);
      expect(devices.any((d) => d.id == other.id), isFalse);
    },
  );

  test('signing out a device invalidates its token', () async {
    final a = await repo.signIn('demo@example.com', 'password123');
    final b = await repo.signIn('demo@example.com', 'password123');
    final aDevice = (await repo.devices(
      b.token,
    )).firstWhere((d) => d.isCurrent == false && d.name == 'This device');
    await repo.signOutDevice(b.token, aDevice.id);
    expect(() => repo.devices(a.token), throwsA(isA<SessionRejectedFailure>()));
  });

  test('deleting the account needs the emailed code', () async {
    final s = await repo.signIn('demo@example.com', 'password123');
    await repo.requestAccountDeletion(s.token);
    expect(() => repo.deleteAccount(s.token, '1'), throwsA(isA<AuthFailure>()));
    await repo.deleteAccount(s.token, FakeAuthRepository.demoCode);
    expect(
      () => repo.signIn('demo@example.com', 'password123'),
      throwsA(isA<AuthFailure>()),
    );
  });

  test('unreachable hook makes calls fail with UnreachableFailure', () {
    repo.unreachable = true;
    expect(
      () => repo.signIn('demo@example.com', 'password123'),
      throwsA(isA<UnreachableFailure>()),
    );
  });

  test('a signed-out token is not accepted again on restore', () async {
    final s = await repo.signIn('demo@example.com', 'password123');
    await repo.signOut(s.token);
    expect(
      () => repo.validateSession(s),
      throwsA(isA<SessionRejectedFailure>()),
    );
  });
}
