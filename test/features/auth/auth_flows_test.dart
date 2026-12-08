import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:ticket_to_mr/features/auth/application/app_lock_controller.dart';
import 'package:ticket_to_mr/features/auth/application/auth_controller.dart';

import '../../helpers/harness.dart';

void main() {
  late Harness h;
  setUp(() => h = Harness());

  Future<void> signInAsDemo(WidgetTester tester) async {
    await h.enter(tester, 'Email', 'demo@example.com');
    await h.enter(tester, 'Password', 'password123');
    await tester.tap(find.widgetWithText(FilledButton, 'Sign In'));
    await tester.pumpAndSettle();
  }

  /// Answers the one-time Face ID offer.
  Future<void> declineOffer(WidgetTester tester) async {
    await tester.tap(find.text('Not now'));
    await tester.pumpAndSettle();
  }

  group('1. App opens', () {
    testWidgets('no saved login: Sign In', (tester) async {
      await h.pumpApp(tester);
      expect(find.widgetWithText(AppBar, 'Sign In'), findsOneWidget);
    });

    testWidgets('saved login: Home', (tester) async {
      await h.saveSession();
      await h.pumpApp(tester);
      expect(find.byKey(const Key('home-email')), findsOneWidget);
      expect(find.text('demo@example.com'), findsOneWidget);
    });

    testWidgets('server unreachable: Home with saved profile', (tester) async {
      await h.saveSession();
      h.repo.unreachable = true;
      await h.pumpApp(tester);
      expect(find.text('demo@example.com'), findsOneWidget);
    });

    testWidgets('server rejects saved login: Sign In', (tester) async {
      await h.saveSession();
      h.repo.forceSessionRejected();
      await h.pumpApp(tester);
      expect(find.widgetWithText(AppBar, 'Sign In'), findsOneWidget);
    });

    testWidgets('biometric lock on: lock screen first, then Home', (
      tester,
    ) async {
      await h.saveSession();
      await h.store.write(lockEnabledKey, 'true');
      await h.pumpApp(tester);
      expect(find.text('App locked'), findsOneWidget);
      expect(find.text('demo@example.com'), findsNothing);

      h.biometrics.succeeds = false;
      await tester.tap(find.text('Unlock'));
      await tester.pumpAndSettle();
      expect(find.text('Could not verify you. Try again.'), findsOneWidget);

      h.biometrics.succeeds = true;
      await tester.tap(find.text('Unlock'));
      await tester.pumpAndSettle();
      expect(find.text('demo@example.com'), findsOneWidget);
    });
  });

  group('2. Sign in with email', () {
    testWidgets('validation errors show inline', (tester) async {
      await h.pumpApp(tester);
      await tester.tap(find.widgetWithText(FilledButton, 'Sign In'));
      await tester.pumpAndSettle();
      expect(find.text('Enter your email'), findsOneWidget);
      expect(find.text('Enter a password'), findsOneWidget);

      await h.enter(tester, 'Email', 'not-an-email');
      await h.enter(tester, 'Password', 'short');
      await tester.tap(find.widgetWithText(FilledButton, 'Sign In'));
      await tester.pumpAndSettle();
      expect(find.text('Enter a valid email'), findsOneWidget);
      expect(find.text('Use at least 8 characters'), findsOneWidget);
    });

    testWidgets('wrong password shows the server message', (tester) async {
      await h.pumpApp(tester);
      await h.enter(tester, 'Email', 'demo@example.com');
      await h.enter(tester, 'Password', 'wrongwrong');
      await tester.tap(find.widgetWithText(FilledButton, 'Sign In'));
      await tester.pumpAndSettle();
      expect(find.text('Incorrect email or password.'), findsOneWidget);
    });

    testWidgets('success offers Face ID once, then opens Home', (tester) async {
      await h.pumpApp(tester);
      await signInAsDemo(tester);
      expect(find.text('Use Face ID or fingerprint?'), findsOneWidget);
      await tester.tap(find.text('Turn on'));
      await tester.pumpAndSettle();
      expect(find.text('demo@example.com'), findsOneWidget);
      expect(h.store.values[lockEnabledKey], 'true');
    });

    testWidgets('declining the offer is remembered', (tester) async {
      await h.pumpApp(tester);
      await signInAsDemo(tester);
      await declineOffer(tester);
      expect(h.store.values[lockOfferedKey], 'true');
      expect(h.store.values[lockEnabledKey], isNull);
    });
  });

  group('3. Register with email', () {
    testWidgets('create account, verify via link, then sign in', (
      tester,
    ) async {
      await h.pumpApp(tester);
      await tester.tap(find.text('New here? Create an account'));
      await tester.pumpAndSettle();

      await h.enter(tester, 'Email', 'new@example.com');
      await h.enter(tester, 'Password', 'password1');
      await h.enter(tester, 'Confirm password', 'password1');
      await tester.tap(find.widgetWithText(FilledButton, 'Create Account'));
      await tester.pumpAndSettle();

      expect(find.text('Check your email'), findsOneWidget);
      expect(find.textContaining('new@example.com'), findsOneWidget);
      // Not logged in and nothing saved.
      expect(h.store.values, isEmpty);

      await tester.tap(find.text('Demo: open the link from the email'));
      await tester.pumpAndSettle();
      expect(
        find.text('Your email is verified. You can sign in now.'),
        findsOneWidget,
      );

      await tester.tap(find.text('Go to Sign In'));
      await tester.pumpAndSettle();
      await h.enter(tester, 'Email', 'new@example.com');
      await h.enter(tester, 'Password', 'password1');
      await tester.tap(find.widgetWithText(FilledButton, 'Sign In'));
      await tester.pumpAndSettle();
      await declineOffer(tester);
      expect(find.text('new@example.com'), findsOneWidget);
    });

    testWidgets('unverified email cannot sign in yet', (tester) async {
      await h.repo.register('new@example.com', 'password1');
      await h.pumpApp(tester);
      await h.enter(tester, 'Email', 'new@example.com');
      await h.enter(tester, 'Password', 'password1');
      await tester.tap(find.widgetWithText(FilledButton, 'Sign In'));
      await tester.pumpAndSettle();
      expect(find.text('Please verify your email first.'), findsOneWidget);
    });

    testWidgets('mismatched passwords and duplicate email show errors', (
      tester,
    ) async {
      await h.pumpApp(tester);
      await tester.tap(find.text('New here? Create an account'));
      await tester.pumpAndSettle();
      await h.enter(tester, 'Email', 'demo@example.com');
      await h.enter(tester, 'Password', 'password1');
      await h.enter(tester, 'Confirm password', 'password2');
      await tester.tap(find.widgetWithText(FilledButton, 'Create Account'));
      await tester.pumpAndSettle();
      expect(find.text('Passwords do not match'), findsOneWidget);

      await h.enter(tester, 'Confirm password', 'password1');
      await tester.tap(find.widgetWithText(FilledButton, 'Create Account'));
      await tester.pumpAndSettle();
      expect(find.text('That email is already registered.'), findsOneWidget);
    });

    testWidgets('an invalid email link shows an error', (tester) async {
      await h.pumpApp(tester);
      GoRouter.of(
        tester.element(find.byType(Scaffold).first),
      ).go('/verify-email?token=bogus');
      await tester.pumpAndSettle();
      expect(find.text('This link is invalid or has expired.'), findsOneWidget);
    });
  });

  group('4. Sign in with Google, Apple or Facebook', () {
    for (final provider in ['Google', 'Apple', 'Facebook']) {
      testWidgets('$provider: picking an account signs in', (tester) async {
        await h.pumpApp(tester);
        await tester.tap(find.byTooltip('Continue with $provider'));
        await tester.pumpAndSettle();
        await tester.tap(find.textContaining('$provider User'));
        await tester.pumpAndSettle();
        // Same Face ID offer and Home as email sign-in.
        expect(find.text('Use Face ID or fingerprint?'), findsOneWidget);
        await declineOffer(tester);
        expect(
          find.text('${provider.toLowerCase()}.user@example.com'),
          findsOneWidget,
        );
      });
    }

    testWidgets('closing the provider window shows nothing', (tester) async {
      await h.pumpApp(tester);
      await tester.tap(find.byTooltip('Continue with Google'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(AppBar, 'Sign In'), findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);
      expect(find.textContaining('went wrong'), findsNothing);
    });
  });

  group('5. Forgot password', () {
    testWidgets('email, code, new password, then sign in', (tester) async {
      await h.pumpApp(tester);
      await tester.tap(find.text('Forgot password?'));
      await tester.pumpAndSettle();
      await h.enter(tester, 'Email', 'demo@example.com');
      await tester.tap(find.text('Send code'));
      await tester.pumpAndSettle();

      expect(find.text('Reset password'), findsWidgets);
      await h.enter(tester, 'Code', '123456');
      await h.enter(tester, 'New password', 'brandnew123');
      await tester.tap(find.text('Set new password'));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(AppBar, 'Sign In'), findsOneWidget);

      await h.enter(tester, 'Email', 'demo@example.com');
      await h.enter(tester, 'Password', 'brandnew123');
      await tester.tap(find.widgetWithText(FilledButton, 'Sign In'));
      await tester.pumpAndSettle();
      await declineOffer(tester);
      expect(find.text('demo@example.com'), findsOneWidget);
    });

    testWidgets('wrong code shows an error', (tester) async {
      await h.pumpApp(tester);
      await tester.tap(find.text('Forgot password?'));
      await tester.pumpAndSettle();
      await h.enter(tester, 'Email', 'demo@example.com');
      await tester.tap(find.text('Send code'));
      await tester.pumpAndSettle();
      await h.enter(tester, 'Code', '000000');
      await h.enter(tester, 'New password', 'brandnew123');
      await tester.tap(find.text('Set new password'));
      await tester.pumpAndSettle();
      expect(find.text('That code is invalid or has expired.'), findsOneWidget);
    });
  });

  group('6. Inside the app', () {
    Future<void> openFromHome(WidgetTester tester, String item) async {
      await tester.tap(find.text(item));
      await tester.pumpAndSettle();
    }

    testWidgets('change password needs the current password', (tester) async {
      await h.saveSession();
      await h.pumpApp(tester);
      await openFromHome(tester, 'Change password');
      await h.enter(tester, 'Current password', 'wrongwrong');
      await h.enter(tester, 'New password', 'brandnew123');
      await tester.tap(find.text('Save password'));
      await tester.pumpAndSettle();
      expect(find.text('Your current password is incorrect.'), findsOneWidget);

      await h.enter(tester, 'Current password', 'password123');
      await tester.tap(find.text('Save password'));
      await tester.pumpAndSettle();
      expect(find.text('Home'), findsWidgets);
      await h.repo.signIn('demo@example.com', 'brandnew123');
    });

    testWidgets('social accounts set a first password without a current one', (
      tester,
    ) async {
      await h.pumpApp(tester);
      await tester.tap(find.byTooltip('Continue with Google'));
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('Google User'));
      await tester.pumpAndSettle();
      await declineOffer(tester);

      await openFromHome(tester, 'Set a password');
      expect(find.text('Current password'), findsNothing);
      await h.enter(tester, 'New password', 'firstpass1');
      await tester.tap(find.text('Save password'));
      await tester.pumpAndSettle();
      expect(
        find.text('Change password'),
        findsOneWidget,
      ); // now listed on Home
      await h.repo.signIn('google.user@example.com', 'firstpass1');
    });

    testWidgets('edit profile name and photo', (tester) async {
      await h.saveSession();
      await h.pumpApp(tester);
      await openFromHome(tester, 'Account profile');
      await tester.enterText(find.widgetWithText(TextField, 'Name'), 'Dee');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(find.text('Profile saved.'), findsOneWidget);

      await tester.tap(find.text('Change photo'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('avatar-2')));
      await tester.pumpAndSettle();

      final c = ProviderScope.containerOf(
        tester.element(find.byType(Scaffold).first),
      );
      final user = c.read(authControllerProvider).user!;
      expect(user.displayName, 'Dee');
      expect(user.avatarIndex, 2);
    });

    testWidgets('active devices: sign another device out', (tester) async {
      await h.saveSession();
      await h.pumpApp(tester);
      await openFromHome(tester, 'Active devices');
      expect(find.textContaining('(this one)'), findsOneWidget);
      expect(find.text('iPad (iOS)'), findsOneWidget);

      await tester.tap(find.widgetWithText(TextButton, 'Sign out').at(0));
      await tester.pumpAndSettle();
      expect(find.text('Pixel 8 (Android)'), findsNothing);
      expect(find.text('iPad (iOS)'), findsOneWidget);
    });

    testWidgets('active devices: signing out this device returns to Sign In', (
      tester,
    ) async {
      await h.saveSession();
      await h.pumpApp(tester);
      await openFromHome(tester, 'Active devices');
      final current = find.ancestor(
        of: find.textContaining('(this one)'),
        matching: find.byType(ListTile),
      );
      await tester.tap(
        find.descendant(of: current, matching: find.text('Sign out')),
      );
      await tester.pumpAndSettle();
      expect(find.widgetWithText(AppBar, 'Sign In'), findsOneWidget);
      expect(h.store.values, isEmpty);
    });

    testWidgets('delete account with the emailed code', (tester) async {
      await h.saveSession();
      await h.pumpApp(tester);
      await openFromHome(tester, 'Account profile');
      await tester.tap(find.widgetWithText(OutlinedButton, 'Delete account'));
      await tester.pumpAndSettle();
      expect(find.textContaining('We emailed you a code'), findsOneWidget);

      await tester.enterText(find.widgetWithText(TextField, 'Code'), '123456');
      await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(AppBar, 'Sign In'), findsOneWidget);
      expect(h.store.values, isEmpty);
      await expectLater(
        h.repo.signIn('demo@example.com', 'password123'),
        throwsA(anything),
      );
    });

    testWidgets('delete account with a wrong code keeps the account', (
      tester,
    ) async {
      await h.saveSession();
      await h.pumpApp(tester);
      await openFromHome(tester, 'Account profile');
      await tester.tap(find.widgetWithText(OutlinedButton, 'Delete account'));
      await tester.pumpAndSettle();
      await tester.enterText(find.widgetWithText(TextField, 'Code'), '999999');
      await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
      await tester.pumpAndSettle();
      expect(find.text('That code is invalid or has expired.'), findsOneWidget);
      await h.repo.signIn('demo@example.com', 'password123');
    });

    testWidgets('lock switch on Home turns the lock on and off', (
      tester,
    ) async {
      await h.saveSession();
      await h.pumpApp(tester);
      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();
      expect(h.store.values[lockEnabledKey], 'true');
      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();
      expect(h.store.values[lockEnabledKey], 'false');
    });

    testWidgets('log out clears local data and returns to Sign In', (
      tester,
    ) async {
      await h.saveSession();
      await h.pumpApp(tester);
      await openFromHome(tester, 'Log out');
      expect(find.widgetWithText(AppBar, 'Sign In'), findsOneWidget);
      expect(h.store.values, isEmpty);
    });
  });
}
